# Tests for the GDELT recorder. They use small made-up data, so they do not
# download anything from GDELT. Run from the gdelt-sdk folder:
#   julia --project=. test/runtests.jl
using Test, Dates, TOML, SHA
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
        @test_throws G.FormatChanged G.process_zip(make_zip("a\tb\n"), other, filters, dir)
        @test !isfile(G.meta_path(dir, filters, other))
        @test isempty(G.prune_backup(dir, filters; now_utc = DateTime(2026, 12, 1)))
        # An empty file is an ordinary error, not a changed format
        @test_throws ErrorException G.process_zip(make_zip(""), "20261101003000.gkg.csv.zip", filters, dir)
        # The details file says whether the hash was checked
        @test info["md5_verified"] == true
    end
end

# ================================================================ Running continuously

# --- Which batches are still to fetch

@testset "missing batches" begin
    stamp(s) = s * ".gkg.csv.zip"
    latest = stamp("20261101010000")
    @test G.batches_after(nothing, latest) == [latest]
    @test G.batches_after(latest, latest) == String[]
    @test G.batches_after(stamp("20261101004500"), latest) == [latest]
    # Across an hour boundary, one name for each 15-minute slot
    @test G.batches_after(stamp("20261101003000"), latest) ==
          [stamp("20261101004500"), latest]
    # Across midnight
    @test G.batches_after(stamp("20261031234500"), stamp("20261101001500")) ==
          [stamp("20261101000000"), stamp("20261101001500")]
    # Not a whole number of slots apart: only the newest
    @test G.batches_after(stamp("20261101000700"), latest) == [latest]
    # Newer than the newest listed: nothing to do
    @test G.batches_after(latest, stamp("20261101003000")) == String[]
end

# --- A pretend GDELT and a helper that runs the recorder against it

const FILTER_TEXT = "keywords = [\"nfl\"]\n"
const FILTER_VERSION = bytes2hex(sha256(FILTER_TEXT))[1:12]
const S = ["20261101000000", "20261101001500", "20261101003000", "20261101004500", "20261101010000"]
batch_file(stamp) = stamp * ".gkg.csv.zip"
meta_file(dir, stamp) = joinpath(dir, "matches", FILTER_VERSION, stamp * ".meta.toml")
good_zip() = make_zip(make_row(url = "nfl-game") * "\n" * make_row(url = "weather") * "\n")
read_beat(dir) = TOML.parsefile(G.heartbeat_path(dir))
log_of(dir) = read(joinpath(dir, "logs", "recorder.log"), String)

# The zips GDELT has, which one it lists as newest, and whether the internet works.
mutable struct FakeGdelt
    zips::Dict{String,Vector{UInt8}}
    newest::String
    down::Bool
    wrong_hash::Bool
    asked::Vector{String}
end
FakeGdelt(stamps, newest) = FakeGdelt(Dict(batch_file(s) => good_zip() for s in stamps),
                                      batch_file(newest), false, false, String[])

function (fake::FakeGdelt)(url)
    push!(fake.asked, url)
    fake.down && throw(G.NetworkDown(url, "offline"))
    if url == G.LATEST_URL
        zip = fake.zips[fake.newest]
        hash = fake.wrong_hash ? repeat("0", 32) : bytes2hex(md5(zip))
        return Vector{UInt8}("1 abc $(G.FILE_PREFIX)other.export.CSV.zip\n" *
                             "$(length(zip)) $hash $(G.FILE_PREFIX)$(fake.newest)\n")
    end
    name = url[length(G.FILE_PREFIX)+1:end]
    haskey(fake.zips, name) || throw(G.HttpStatus(url, 404))
    return fake.zips[name]
end

# Run the recorder against the pretend GDELT until `pauses` pauses have
# happened. Each cycle ends with one pause of 10 seconds, or two or more of 15
# seconds after a failure. `on_pause(n)` runs at the end of the n-th pause.
struct StopTest <: Exception end
function run_fake(dir, fake; pauses = 1, catchup = 672, free_space = _ -> 100e9,
                  on_pause = n -> nothing)
    path = joinpath(mktempdir(), "filters.toml")
    write(path, FILTER_TEXT)
    settings = (data_dir = dir, poll_seconds = 10.0, max_catchup_batches = catchup,
                warn_free_gb = 10.0, stop_free_gb = 2.0)
    waits = Float64[]
    function pause(seconds)
        push!(waits, seconds)
        on_pause(length(waits))
        length(waits) >= pauses && throw(StopTest())
    end
    try
        G.run_recorder(path, settings; pause, free_space, fetch = fake,
                       clock = () -> DateTime(2026, 11, 1, 1, 5))
    catch e
        e isa StopTest || rethrow()
    end
    return waits
end

@testset "first run starts with the newest batch" begin
    dir = mktempdir()
    fake = FakeGdelt(S, S[5])
    run_fake(dir, fake)
    @test isfile(meta_file(dir, S[5]))
    @test !isfile(meta_file(dir, S[4]) )
    @test G.load_last_batch(dir) == batch_file(S[5])
    @test occursin("starting with the newest batch", log_of(dir))
    beat = read_beat(dir)
    @test beat["state"] == "waiting"
    @test beat["behind_batches"] == 0
    @test beat["latest_done"] == batch_file(S[5])
    @test beat["counters"]["batches_saved"] == 1
    @test beat["counters"]["rows_total"] == 2
    @test beat["counters"]["rows_matched"] == 1
    @test beat["failures"] == 0
    @test beat["free_gb"] == 100.0
    @test beat["filter_version"] == FILTER_VERSION
    @test isfile(joinpath(dir, "matches", FILTER_VERSION, "filters.toml"))
end

@testset "catching up after a stop" begin
    dir = mktempdir()
    G.save_last_batch(dir, batch_file(S[1]))
    fake = FakeGdelt(S, S[5])
    run_fake(dir, fake)
    for s in S[2:5]
        @test isfile(meta_file(dir, s))
    end
    @test G.load_last_batch(dir) == batch_file(S[5])
    @test occursin("Catching up: 4 batches", log_of(dir))
    # Only the newest batch can be checked against GDELT's list.
    @test TOML.parsefile(meta_file(dir, S[2]))["md5_verified"] == false
    @test TOML.parsefile(meta_file(dir, S[5]))["md5_verified"] == true
    beat = read_beat(dir)
    @test beat["counters"]["batches_saved"] == 4
    @test beat["behind_batches"] == 0
end

@testset "nothing new to fetch" begin
    dir = mktempdir()
    fake = FakeGdelt(S[5:5], S[5])
    run_fake(dir, fake; pauses = 2)
    @test read_beat(dir)["counters"]["cycles"] == 2
    @test read_beat(dir)["counters"]["batches_saved"] == 1
    # The list is read every cycle, but the zip only once.
    @test count(==(G.LATEST_URL), fake.asked) == 2
    @test count(==(G.FILE_PREFIX * batch_file(S[5])), fake.asked) == 1
end

@testset "internet down, then back" begin
    dir = mktempdir()
    fake = FakeGdelt(S[5:5], S[5])
    fake.down = true
    middle = Ref{Any}(nothing)
    on_pause(n) = begin
        n == 2 && (middle[] = read_beat(dir))
        n == 6 && (fake.down = false)
    end
    waits = run_fake(dir, fake; pauses = 7, on_pause = on_pause)
    # 30 seconds after the first failure, 60 after the second, then back to normal.
    @test waits == [15.0, 15.0, 15.0, 15.0, 15.0, 15.0, 10.0]
    @test middle[]["state"] == "retrying"
    @test middle[]["failures"] == 1
    @test occursin("Could not reach", log_of(dir))
    @test isfile(meta_file(dir, S[5]))
    beat = read_beat(dir)
    @test beat["state"] == "waiting"
    @test beat["failures"] == 0
    @test G.load_last_batch(dir) == batch_file(S[5])
end

@testset "an older batch GDELT does not have is given up" begin
    dir = mktempdir()
    G.save_last_batch(dir, batch_file(S[1]))
    fake = FakeGdelt([S[1], S[2], S[4], S[5]], S[5])     # no batch S[3]
    run_fake(dir, fake; pauses = 3)
    @test isfile(meta_file(dir, S[2]))
    @test !isfile(meta_file(dir, S[3]))
    @test isfile(meta_file(dir, S[4]))
    @test isfile(meta_file(dir, S[5]))
    @test occursin(S[3], read(joinpath(dir, "state", "missing_batches.txt"), String))
    @test occursin("Giving up on batch $(S[3])", log_of(dir))
    @test G.load_last_batch(dir) == batch_file(S[5])
    counters = read_beat(dir)["counters"]
    @test (counters["batches_saved"], counters["batches_given_up"]) == (3, 1)
end

@testset "too many missed batches" begin
    dir = mktempdir()
    G.save_last_batch(dir, batch_file(S[1]))
    fake = FakeGdelt(S, S[5])
    run_fake(dir, fake; catchup = 2)
    @test !isfile(meta_file(dir, S[2]))
    @test !isfile(meta_file(dir, S[3]))
    @test isfile(meta_file(dir, S[4]))
    @test isfile(meta_file(dir, S[5]))
    @test !any(url -> endswith(url, batch_file(S[2])) || endswith(url, batch_file(S[3])), fake.asked)
    missing_text = read(joinpath(dir, "state", "missing_batches.txt"), String)
    @test occursin("2 batches from $(batch_file(S[2])) to $(batch_file(S[3]))", missing_text)
    counters = read_beat(dir)["counters"]
    @test (counters["batches_saved"], counters["batches_given_up"]) == (2, 2)
    @test G.load_last_batch(dir) == batch_file(S[5])
end

@testset "the newest batch is checked against GDELT's list" begin
    dir = mktempdir()
    fake = FakeGdelt(S[5:5], S[5])
    fake.wrong_hash = true
    run_fake(dir, fake; pauses = 2)
    @test !isfile(meta_file(dir, S[5]))
    @test !isfile(G.last_batch_path(dir))
    @test occursin("Hash mismatch", log_of(dir))
    @test read_beat(dir)["state"] == "retrying"
    @test read_beat(dir)["counters"]["batches_saved"] == 0
end

@testset "a changed file format halts" begin
    dir = mktempdir()
    fake = FakeGdelt(S[5:5], S[5])
    fake.zips[batch_file(S[5])] = make_zip("a\tb\n")
    @test_throws G.HaltRecorder run_fake(dir, fake)
    @test !isfile(G.last_batch_path(dir))
end

@testset "problems that stop the recorder" begin
    # Disk nearly full
    @test_throws G.HaltRecorder run_fake(mktempdir(), FakeGdelt(S[5:5], S[5]); free_space = _ -> 1e9)
    # Filter file missing, or with nothing to search for
    settings = (data_dir = mktempdir(), poll_seconds = 10.0, max_catchup_batches = 1,
                warn_free_gb = 0.0, stop_free_gb = 0.0)
    @test_throws G.HaltRecorder G.run_recorder(joinpath(mktempdir(), "nothing.toml"), settings)
    empty_filters = joinpath(mktempdir(), "filters.toml")
    write(empty_filters, "keywords = []\n")
    @test_throws G.HaltRecorder G.run_recorder(empty_filters, settings)
    # A damaged marker file
    dir = mktempdir()
    mkpath(joinpath(dir, "state"))
    write(G.last_batch_path(dir), "garbage\n")
    @test_throws G.HaltRecorder G.load_last_batch(dir)
end

@testset "settings file" begin
    root = mktempdir()
    @test_throws G.HaltRecorder G.load_settings(joinpath(root, "settings.toml"), root)
    write(joinpath(root, "settings.toml"), "poll_seconds = \"fast\"\n")
    @test_throws G.HaltRecorder G.load_settings(joinpath(root, "settings.toml"), root)
    write(joinpath(root, "settings.toml"), "")
    settings = G.load_settings(joinpath(root, "settings.toml"), root)
    @test settings.data_dir == joinpath(root, "data")
    @test (settings.poll_seconds, settings.max_catchup_batches) == (60.0, 672)
    write(joinpath(root, "settings.toml"), "data_dir = \"out\"\nmax_catchup_batches = 0\n")
    settings = G.load_settings(joinpath(root, "settings.toml"), root)
    @test settings.data_dir == joinpath(root, "out")
    @test settings.max_catchup_batches == 1
end

@testset "download errors" begin
    # Only web problems are worth trying again
    @test G.retryable(G.NetworkDown("u", "x"))
    @test G.retryable(G.HttpStatus("u", 503))
    @test !G.retryable(G.HttpStatus("u", 404))
    @test !G.retryable(ErrorException("Hash mismatch"))
    # A plain error from the library is passed through unchanged
    @test G.classify_download_error(ErrorException("x"), "u") isa ErrorException
end

# --- Heartbeat, one copy at a time, ending a run, main

@testset "heartbeat file" begin
    dir = mktempdir()
    G.write_heartbeat!(dir, Dict{String,Any}("state" => "waiting", "behind" => nothing,
                                             "counters" => Dict{String,Any}("a" => 1)))
    beat = read_beat(dir)
    @test beat["state"] == "waiting"
    @test beat["counters"]["a"] == 1
    @test !haskey(beat, "behind")          # "nothing" is left out
    @test beat["pid"] == getpid()
    @test abs(beat["unix"] - time()) < 60
    @test !isfile(G.heartbeat_path(dir) * ".part")
end

@testset "only one copy at a time" begin
    dir = mktempdir()
    G.claim_lock!(dir)
    @test read(G.pid_path(dir), String) == "$(getpid())\n"
    # This process is not "another copy".
    G.claim_lock!(dir)
    write(G.pid_path(dir), "999999\n")
    @test_throws G.HaltRecorder G.claim_lock!(dir; is_running = pid -> true)
    @test read(G.pid_path(dir), String) == "999999\n"
    # A stale file left by a crashed copy is replaced.
    G.claim_lock!(dir; is_running = pid -> false)
    @test read(G.pid_path(dir), String) == "$(getpid())\n"
    G.release_lock!(dir)
    @test !isfile(G.pid_path(dir))
    # Releasing leaves another copy's file alone.
    write(G.pid_path(dir), "999999\n")
    G.release_lock!(dir)
    @test isfile(G.pid_path(dir))
    # The real check: neither this test process nor a missing process is the recorder.
    @test !G.recorder_running(getpid())
    @test !G.recorder_running(99999999)
end

@testset "ending a run" begin
    dir = mktempdir()
    state() = read_beat(dir)["state"]
    @test G.end_run!(dir, InterruptException()) == 0
    @test state() == "stopped"
    @test G.end_run!(dir, G.HaltRecorder("Disk is full.")) == 0
    @test state() == "halted"
    @test occursin("Disk is full.", read_beat(dir)["reason"])
    @test G.end_run!(dir, ErrorException("boom")) == 1
    @test state() == "crashed"
    @test occursin("boom", log_of(dir))
    @test G.end_run!(nothing, G.HaltRecorder("No folder known.")) == 0
end

@testset "main" begin
    root = mktempdir()
    mkpath(joinpath(root, "config"))
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT)
    write(joinpath(root, "config", "settings.toml"),
          "data_dir = \"out\"\nwarn_free_gb = 0\nstop_free_gb = 0\n")
    data = joinpath(root, "out")

    # A run of zero seconds starts, does no cycle and finishes (no internet needed).
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "finished"
    @test !isfile(G.pid_path(data))

    # A filter file with no keywords halts: exit code 0, so no restart loop.
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n")
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "halted"
    @test !isfile(G.pid_path(data))

    # An argument that is not a number is a halt with a short message.
    @test G.main(root, ["soon"]) == 0

    # A lock file naming a process that is not the recorder is stale, so this run proceeds.
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT)
    write(G.pid_path(data), "99999999\n")
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "finished"
    @test !isfile(G.pid_path(data))
end

# --- The watchdog is a script, so load it as a module of its own.

module WatchdogForTests
    include(joinpath(@__DIR__, "..", "bin", "watchdog.jl"))
end

@testset "watchdog" begin
    W = WatchdogForTests
    dir = mktempdir()
    now_unix = 1_000_000.0
    beat(fields...) = begin
        G.write_atomic(G.heartbeat_path(dir),
                       sprint(io -> TOML.print(io, Dict{String,Any}(fields...))))
        W.check(dir; now_unix = now_unix)
    end

    @test !W.check(dir; now_unix = now_unix)[1]     # no heartbeat file yet

    @test beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 600)[1]
    @test beat("state" => "working", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 100)[1]
    @test beat("state" => "retrying", "unix" => now_unix - 30, "last_batch_unix" => now_unix - 100)[1]
    # Heartbeat too old: dead or stuck
    @test !beat("state" => "waiting", "unix" => now_unix - 500, "last_batch_unix" => now_unix - 600)[1]
    # No batch finished for over 45 minutes
    @test !beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 3000)[1]
    @test beat("state" => "stopped", "unix" => now_unix - 99999)[1]
    @test beat("state" => "finished", "unix" => now_unix - 99999)[1]
    @test !beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")[1]
    @test !beat("state" => "crashed", "unix" => now_unix - 5)[1]

    healthy, lines = beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")
    @test any(line -> occursin("Disk is full.", line), lines)

    # Missing batches are mentioned.
    _, lines = beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 60,
                    "counters" => Dict{String,Any}("batches_given_up" => 2))
    @test any(line -> occursin("2 batch(es) are missing", line), lines)

    # Warnings from the log are shown.
    G.append_line(joinpath(dir, "logs", "recorder.log"), "2026-12-07T10:00:00.000Z WARN Test warning")
    _, lines = beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 60)
    @test any(line -> occursin("Test warning", line), lines)
end
