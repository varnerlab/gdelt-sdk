# Tests for the GDELT recorder. They use small made-up data, so they do not
# download anything from GDELT. Run from the gdelt-sdk folder:
#   julia --project=. test/runtests.jl
using Test, Dates, TOML
using CodecZlib, MD5, ZipArchives

include(joinpath(@__DIR__, "..", "src", "GdeltRecorder.jl"))
using .GdeltRecorder
const G = GdeltRecorder

# Build a fake 27-column row, filling in only the columns a test needs.
function make_row(; url = "", themes = "", persons = "", names = "", extras = "")
    fields = fill("", 27)
    fields[5] = url
    fields[9] = themes
    fields[13] = persons
    fields[24] = names
    fields[27] = extras
    return join(fields, '\t')
end

# Build a zip in memory holding one file, like a GDELT download.
function make_zip(text)
    io = IOBuffer()
    ZipWriter(io) do writer
        zip_newfile(writer, "batch.gkg.csv")
        write(writer, text)
    end
    return take!(io)
end

# Test filters, plus a shortcut that checks whether one row matches.
filters = G.Filters([G.as_words("nfl"), G.as_words("Federal Reserve")], Set(["TEST_THEME"]), "testversion")
matches(row) = G.row_matches(split(row, '\t'), filters)

# Which rows are kept: whole words only, one name at a time, exact theme
# codes, page titles, and rows containing invalid characters.
@testset "filtering" begin
    @test matches(make_row(url = "https://example.com/nfl-week-12"))
    @test !matches(make_row(url = "https://example.com/inflation-report"))
    @test matches(make_row(names = "Federal Reserve,15;Other Name,40"))
    @test !matches(make_row(names = "Federal,15;Reserve,40"))
    @test matches(make_row(themes = "TEST_THEME,120;"))
    @test !matches(make_row(themes = "TEST_THEME_OTHER,120;"))
    @test matches(make_row(extras = "<PAGE_TITLE>NFL scores</PAGE_TITLE>"))
    bad = vcat(Vector{UInt8}(make_row(url = "nfl", persons = "x")), UInt8[0xff, 0x0a])
    @test length(G.filter_rows(bad, filters).matched) == 1
end

# Loading filters: reject a file with no usable terms, and clean up keywords.
@testset "filter file" begin
    path = tempname()
    write(path, "keywords = [\"\", \"--\"]\nthemes = []\n")
    @test_throws ErrorException G.load_filters(path)
    write(path, "keywords = [\"NBA\"]\n")
    @test G.load_filters(path).keywords == [" nba "]
end

# Reading the latest-file list, and rejecting a wrong size or hash.
@testset "download checks" begin
    listing = """
    38824 ea04b231357cda92e17ac2d747d147b8 http://data.gdeltproject.org/gdeltv2/20261128114500.export.CSV.zip
    2574681 6a052698271b9994e5eecfcf8e18a0c6 http://data.gdeltproject.org/gdeltv2/20261128114500.gkg.csv.zip
    """
    latest = G.parse_lastupdate(listing)
    @test latest.size == 2574681
    @test latest.name == "20261128114500.gkg.csv.zip"
    @test_throws ErrorException G.parse_lastupdate("")
    data = Vector{UInt8}("abc")
    @test G.verify_download(data, 3, "900150983cd24fb0d6963f7d28e17f72")
    @test_throws ErrorException G.verify_download(data, 4, "900150983cd24fb0d6963f7d28e17f72")
    @test_throws ErrorException G.verify_download(data, 3, repeat("0", 32))
end

# Retrying: succeed on a later try, give up after the last one, and do not
# retry other errors. Waits are recorded or skipped, so the test is fast.
# Retry warnings printed here are expected.
@testset "retries" begin
    calls = Ref(0)
    waits = Int[]
    flaky() = (calls[] += 1) < 3 ? error("not ready") : "ok"
    result = G.with_retries(flaky; wait_seconds = 7, pause = s -> push!(waits, s),
                            can_retry = e -> true)
    @test result == "ok"
    @test (calls[], waits) == (3, [7, 7])

    # Gives up after the last attempt
    calls[] = 0
    always() = (calls[] += 1; error("still missing"))
    @test_throws ErrorException G.with_retries(always; attempts = 4, pause = s -> nothing,
                                               can_retry = e -> true)
    @test calls[] == 4

    # By default only web request errors are retried
    calls[] = 0
    @test_throws ErrorException G.with_retries(always; pause = s -> nothing)
    @test calls[] == 1
end

# Saving: matching rows are unchanged, a repeat run is skipped, and only old,
# processed backups are removed. Files go in a temporary folder.
@testset "storage" begin
    mktempdir() do dir
        name = "20261101000000.gkg.csv.zip"
        keep = make_row(url = "nfl")
        zipbytes = make_zip(keep * "\n" * make_row(url = "weather") * "\n")
        first_run = G.process_zip(zipbytes, name, filters, dir)
        @test (first_run.status, first_run.total, first_run.matched) == (:saved, 2, 1)
        saved = joinpath(dir, "matches", "testversion", "20261101000000.gkg.tsv.gz")
        @test String(transcode(GzipDecompressor, read(saved))) == keep * "\n"
        info = TOML.parsefile(G.meta_path(dir, filters, name))
        @test info["batch_time_utc"] == "2026-11-01T00:00:00Z"
        @test G.process_zip(zipbytes, name, filters, dir).status == :skipped

        backup = joinpath(dir, "raw_zips", name)
        @test isempty(G.prune_backup(dir, filters; now_utc = DateTime(2026, 11, 5)))
        @test isfile(backup)
        @test G.prune_backup(dir, filters; now_utc = DateTime(2026, 11, 9)) == [name]
        @test isfile(saved)

        # A changed format fails and the unprocessed backup is kept
        other = "20261101001500.gkg.csv.zip"
        @test_throws ErrorException G.process_zip(make_zip("a\tb\n"), other, filters, dir)
        @test !isfile(G.meta_path(dir, filters, other))
        @test isempty(G.prune_backup(dir, filters; now_utc = DateTime(2026, 12, 1)))
    end
end
