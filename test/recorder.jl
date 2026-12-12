# =============================================================================
# GdeltSDK | the tests of the recorder
# =============================================================================
# The recorder downloads the English GKG file of each 15-minute batch that
# GDELT publishes, and keeps the rows that match the filters of
# config/filters.toml. GKG means Global Knowledge Graph: each row of a GKG file
# describes one news article, in 27 columns separated by tabs.
#
# These tests use small made-up GKG rows, and a pretend GDELT on the local
# server, so no test downloads from GDELT.
# =============================================================================
using GdeltSDK
using Dates
using TOML
using SHA
using CodecZlib
using MD5
using ZipArchives

# the tests of the parts of the recorder that are not in the package yet -
include("recorder_old.jl");

"""
    gkg_row(; url = "", themes = "", persons = "", names = "", extras = "") -> String

A made-up GKG row of 27 columns, with a value in the columns that a test needs:
`DocumentIdentifier` (`url`), `V2Themes` (`themes`), `V2Persons` (`persons`),
`AllNames` (`names`), and `Extras` (`extras`). Every other column is empty.
"""
function gkg_row(; url::String = "", themes::String = "", persons::String = "",
    names::String = "", extras::String = "")::String

    fields = fill("", 27);
    fields[5] = url;
    fields[9] = themes;
    fields[13] = persons;
    fields[24] = names;
    fields[27] = extras;

    return join(fields, '\t');
end

# the filters of the tests: two keywords and one theme -
const TEST_FILTERS = GdeltFilters(
    [GdeltSDK._normalize_words("nfl"), GdeltSDK._normalize_words("Federal Reserve")],
    Set(["TEST_THEME"]), "testversion", UInt8[]);

"""
    row_matches(row::String, filters::GdeltFilters = TEST_FILTERS) -> Bool

Whether the recorder keeps the GKG row `row` under `filters`.
"""
function row_matches(row::String, filters::GdeltFilters = TEST_FILTERS)::Bool
    return GdeltSDK._row_matches(split(row, '\t'), filters);
end

@testset "recorder: which rows match the filters" begin

    # a keyword matches a whole word of the address, and no part of a word -
    @test row_matches(gkg_row(url = "https://example.com/nfl-week-12")) == true
    @test row_matches(gkg_row(url = "https://example.com/inflation-report")) == false

    # a phrase matches inside one name, and never across two names -
    @test row_matches(gkg_row(names = "Federal Reserve,15;Other Name,40")) == true
    @test row_matches(gkg_row(names = "Federal,15;Reserve,40")) == false
    @test row_matches(gkg_row(persons = "Federal Reserve,15")) == true

    # a theme code matches exactly -
    @test row_matches(gkg_row(themes = "TEST_THEME,120;")) == true
    @test row_matches(gkg_row(themes = "TEST_THEME_OTHER,120;")) == false
    @test row_matches(gkg_row(themes = "test_theme,120;")) == false

    # a keyword matches the title of the page -
    @test row_matches(gkg_row(extras = "<PAGE_TITLE>NFL scores</PAGE_TITLE>")) == true
    @test row_matches(gkg_row(extras = "<PAGE_TITLE>Weather</PAGE_TITLE>")) == false

    # a row with nothing to match -
    @test row_matches(gkg_row()) == false
end

@testset "recorder: a keyword that is a number does not match the offset of a name" begin

    numbers = GdeltFilters([GdeltSDK._normalize_words("15")], Set{String}(), "testversion", UInt8[]);

    # the 15 after the comma is where the name is in the article, not a part of the name -
    @test row_matches(gkg_row(names = "Other Name,15"), numbers) == false
    @test row_matches(gkg_row(persons = "Other Name,15"), numbers) == false
    @test row_matches(gkg_row(names = "Area 15,40"), numbers) == true

    # a name with no offset is searched whole -
    @test row_matches(gkg_row(names = "Area 15"), numbers) == true
end

@testset "recorder: the rows of a GKG file" begin

    keep = gkg_row(url = "https://example.com/nfl");
    drop = gkg_row(url = "https://example.com/weather");

    rows = GdeltSDK._filter_rows(Vector{UInt8}(keep * "\n" * drop * "\n" * "a\tb\n"), TEST_FILTERS);
    @test rows.total == 3
    @test rows.malformed == 1
    @test rows.matched == [keep]

    # bytes that are not valid UTF-8, inside the name that holds the keyword. The
    # row matches, and the row is kept with the bytes that GDELT wrote -
    damaged = gkg_row(names = "nfl \xff team,10");
    rows = GdeltSDK._filter_rows(Vector{UInt8}(damaged * "\n"), TEST_FILTERS);
    @test length(rows.matched) == 1
    @test Vector{UInt8}(rows.matched[1]) == Vector{UInt8}(damaged)

    # a file with Windows line endings: a line that holds only a carriage return
    # is a blank line, not a row with the wrong number of columns -
    rows = GdeltSDK._filter_rows(Vector{UInt8}(keep * "\r\n\r\n" * keep * "\r\n"), TEST_FILTERS);
    @test rows.total == 2
    @test rows.malformed == 0
    @test rows.matched == [keep * "\r", keep * "\r"]

    # a file with no row -
    rows = GdeltSDK._filter_rows(Vector{UInt8}("\r\n\n"), TEST_FILTERS);
    @test rows.total == 0
    @test isempty(rows.matched) == true
end

@testset "recorder: the filter file" begin

    path = tempname();

    # a keyword is stored as lower-case words with a space at each end -
    text = "keywords = [\"NBA\", \"Federal-Reserve\"]\n";
    write(path, text);
    filters = GdeltSDK._load_filters(path);
    @test filters.keywords == [" nba ", " federal reserve "]
    @test isempty(filters.themes) == true

    # the version is made from the bytes of the file, and the filters keep those bytes -
    @test filters.source == Vector{UInt8}(text)
    @test filters.version == bytes2hex(sha256(text))[1:12]

    # a keyword with no letter or digit is dropped, and so is an empty theme -
    write(path, "keywords = [\"\", \"--\", \"nfl\"]\nthemes = [\"\", \" \", \"ECON_INFLATION\"]\n");
    filters = GdeltSDK._load_filters(path);
    @test filters.keywords == [" nfl "]
    @test filters.themes == Set(["ECON_INFLATION"])

    # a file with nothing to search for is refused, and the message names the file -
    for text ∈ ["keywords = [\"\", \"--\"]\nthemes = []\n", "themes = [\"\"]\n", "", "keywords = \"nfl\"\n",
        "keywords = [1, 2]\n", "themes = \"ECON_INFLATION\"\n"]
        write(path, text);
        @test_throws ArgumentError GdeltSDK._load_filters(path)
        message = "";
        try
            GdeltSDK._load_filters(path);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin(path, message) == true
    end

    # a file that is not TOML is refused -
    write(path, "keywords = [\n");
    @test_throws ArgumentError GdeltSDK._load_filters(path)
end

"""
    zip_of(text::String) -> Vector{UInt8}

The bytes of a zip that holds one file with the content `text`, the form of a
GKG zip that GDELT publishes.
"""
function zip_of(text::String)::Vector{UInt8}

    io = IOBuffer();
    writer = ZipWriter(io);
    zip_newfile(writer, "batch.gkg.csv");
    write(writer, text);
    close(writer);

    return take!(io);
end

"""
    damaged(zipbytes::Vector{UInt8}, word::String) -> Vector{UInt8}

A copy of the zip `zipbytes` with one bit changed inside `word`, a word of the
file that the zip holds. The copy still starts like a zip, and fails the CRC
check of its entry.
"""
function damaged(zipbytes::Vector{UInt8}, word::String)::Vector{UInt8}

    bytes = copy(zipbytes);
    spot = first(findfirst(Vector{UInt8}(word), bytes));
    bytes[spot] = xor(bytes[spot], 0x01);

    return bytes;
end

"""
    part_files(folder::String) -> Vector{String}

Every file under `folder` whose name ends in `.part`, the temporary name of a
file that the recorder is writing.
"""
function part_files(folder::String)::Vector{String}

    found = String[];
    for (root, _, files) ∈ walkdir(folder)
        for file ∈ files
            if (endswith(file, ".part") == true)
                push!(found, joinpath(root, file));
            end
        end
    end

    return found;
end

@testset "recorder: checking a download against GDELT's list" begin

    name = "20261128114500.gkg.csv.zip";
    data = Vector{UInt8}("abc");

    @test GdeltSDK._verify_download(name, data, 3, "900150983cd24fb0d6963f7d28e17f72") === nothing
    @test GdeltSDK._verify_download(name, data, 3, "900150983CD24FB0D6963F7D28E17F72") === nothing
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._verify_download(name, data, 4, "900150983cd24fb0d6963f7d28e17f72")
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._verify_download(name, data, 3, repeat("0", 32))
end

@testset "recorder: the name and the time of a batch" begin

    @test GdeltSDK._batch_time("20261101001500.gkg.csv.zip") == DateTime(2026, 11, 1, 0, 15)
    @test GdeltSDK._batch_name(DateTime(2026, 11, 1, 0, 15)) == "20261101001500.gkg.csv.zip"

    # 14 digits that are not a date, and a name of another file -
    @test isnothing(GdeltSDK._batch_time("20261301000000.gkg.csv.zip")) == true
    @test isnothing(GdeltSDK._batch_time("20261101001500.export.CSV.zip")) == true
    @test isnothing(GdeltSDK._batch_time("garbage")) == true
end

@testset "recorder: saving a batch" begin

    dir = mktempdir();
    name = "20261101000000.gkg.csv.zip";
    keep = gkg_row(url = "nfl");
    zipbytes = zip_of(keep * "\n" * gkg_row(url = "weather") * "\n");

    # the matching rows are saved as GDELT wrote them, with a file that describes the batch -
    first_run = GdeltSDK._store_batch!(zipbytes, name, TEST_FILTERS, dir;
        downloaded_at = DateTime(2026, 11, 1, 0, 3, 20));
    @test first_run == (status = :saved, total = 2, matched = 1, malformed = 0)
    saved = joinpath(dir, "matches", "testversion", "20261101000000.gkg.tsv.gz");
    @test String(transcode(GzipDecompressor, read(saved))) == keep * "\n"
    info = TOML.parsefile(GdeltSDK._meta_path(dir, TEST_FILTERS, name));
    @test info["source_file"] == name
    @test info["batch_time_utc"] == "2026-11-01T00:00:00Z"
    @test info["downloaded_at_utc"] == "2026-11-01T00:03:20Z"
    @test info["filter_version"] == "testversion"
    @test info["total_rows"] == 2
    @test info["matched_rows"] == 1
    @test info["malformed_rows"] == 0

    # the zip is kept as a backup, and no temporary file is left -
    backup = joinpath(dir, "raw_zips", name);
    @test read(backup) == zipbytes
    @test isempty(part_files(dir)) == true

    # a caller that did not check the zip against GDELT's list does not claim the check -
    @test info["md5_verified"] == false
    other = "20261101001500.gkg.csv.zip";
    GdeltSDK._store_batch!(zipbytes, other, TEST_FILTERS, dir; md5_verified = true);
    @test TOML.parsefile(GdeltSDK._meta_path(dir, TEST_FILTERS, other))["md5_verified"] == true

    # a batch that is complete is skipped -
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == true
    @test GdeltSDK._store_batch!(zipbytes, name, TEST_FILTERS, dir) ==
        (status = :skipped, total = 0, matched = 0, malformed = 0)

    # a batch with no matching row still has a gzip, which holds nothing -
    none = "20261101003000.gkg.csv.zip";
    result = GdeltSDK._store_batch!(zip_of(gkg_row(url = "weather") * "\n"), none, TEST_FILTERS, dir);
    @test (result.status, result.total, result.matched) == (:saved, 1, 0)
    @test isempty(transcode(GzipDecompressor, read(joinpath(dir, "matches", "testversion",
        "20261101003000.gkg.tsv.gz")))) == true

    # a name that is not the name of a GKG zip is a mistake of the caller -
    @test_throws ArgumentError GdeltSDK._store_batch!(zipbytes, "20261101000000.export.CSV.zip", TEST_FILTERS, dir)
end

@testset "recorder: a batch is complete when its gzip and its description both exist" begin

    dir = mktempdir();
    name = "20261101000000.gkg.csv.zip";
    keep = gkg_row(url = "nfl");
    zipbytes = zip_of(keep * "\n");
    GdeltSDK._store_batch!(zipbytes, name, TEST_FILTERS, dir);
    saved = joinpath(dir, "matches", "testversion", "20261101000000.gkg.tsv.gz");
    meta = GdeltSDK._meta_path(dir, TEST_FILTERS, name);
    backup = joinpath(dir, "raw_zips", name);
    long_after = DateTime(2026, 12, 1);

    # the gzip is lost and the description survives: the batch is not complete,
    # the backup is not pruned, and the batch is saved again -
    rm(saved);
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == false
    @test isempty(GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = long_after)) == true
    @test isfile(backup) == true
    @test GdeltSDK._store_batch!(zipbytes, name, TEST_FILTERS, dir).status == :saved
    @test String(transcode(GzipDecompressor, read(saved))) == keep * "\n"

    # an empty description, and a description that is not TOML -
    write(meta, "");
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == false
    write(meta, "source_file = [\n");
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == false
    @test isempty(GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = long_after)) == true

    # the description is lost and the gzip survives -
    rm(meta);
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == false
    @test GdeltSDK._store_batch!(zipbytes, name, TEST_FILTERS, dir).status == :saved
    @test GdeltSDK._is_complete(dir, TEST_FILTERS, name) == true
end

@testset "recorder: a zip that cannot be read" begin

    dir = mktempdir();
    name = "20261101000000.gkg.csv.zip";
    backup = joinpath(dir, "raw_zips", name);
    good = zip_of(gkg_row(url = "nfl") * "\n" * gkg_row(url = "weather") * "\n");
    bad = damaged(good, "weather");
    @test bad[1:2] == [0x50, 0x4b]

    # a zip that fails its CRC check is a problem with the batch, and is never kept as a backup -
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(bad, name, TEST_FILTERS, dir)
    @test isfile(backup) == false
    @test isnothing(GdeltSDK._read_backup(dir, name)) == true

    # bytes that are not a zip, a zip with two files, and a file with no rows -
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(Vector{UInt8}("<html>"), name, TEST_FILTERS, dir)
    io = IOBuffer();
    writer = ZipWriter(io);
    zip_newfile(writer, "a.csv");
    write(writer, "x");
    zip_newfile(writer, "b.csv");
    write(writer, "y");
    close(writer);
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(take!(io), name, TEST_FILTERS, dir)
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(zip_of(""), name, TEST_FILTERS, dir)
    @test isfile(GdeltSDK._meta_path(dir, TEST_FILTERS, name)) == false

    # a bad backup that an earlier version left behind is not read, and the next good zip replaces it -
    rm(backup; force = true);
    mkpath(dirname(backup));
    write(backup, bad);
    @test isnothing(GdeltSDK._read_backup(dir, name)) == true
    @test GdeltSDK._store_batch!(good, name, TEST_FILTERS, dir).status == :saved
    @test read(backup) == good
    @test GdeltSDK._read_backup(dir, name) == good

    # every row with the wrong number of columns: GDELT changed the format. The backup is kept -
    other = "20261101001500.gkg.csv.zip";
    @test_throws GdeltSDK._GdeltFormatChanged GdeltSDK._store_batch!(zip_of("a\tb\n"), other, TEST_FILTERS, dir)
    @test isfile(GdeltSDK._meta_path(dir, TEST_FILTERS, other)) == false
    @test isfile(joinpath(dir, "raw_zips", other)) == true

    # the pruning removes the backup of the complete batch, and keeps the backup that was never processed -
    @test GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = DateTime(2026, 12, 1)) == [name]
    @test isfile(joinpath(dir, "raw_zips", other)) == true
end

@testset "recorder: pruning the backups" begin

    dir = mktempdir();
    name = "20261101000000.gkg.csv.zip";
    GdeltSDK._store_batch!(zip_of(gkg_row(url = "nfl") * "\n"), name, TEST_FILTERS, dir);
    backup = joinpath(dir, "raw_zips", name);
    saved = joinpath(dir, "matches", "testversion", "20261101000000.gkg.tsv.gz");

    # a backup is kept for seven days after the time of its batch, to the second -
    @test isempty(GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = DateTime(2026, 11, 5))) == true
    @test isempty(GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = DateTime(2026, 11, 8))) == true
    @test isfile(backup) == true

    # a file of raw_zips whose 14 digits are not a date, and a file of another kind, stay where they are -
    odd = joinpath(dir, "raw_zips", "20261301000000.gkg.csv.zip");
    write(odd, "x");
    write(joinpath(dir, "raw_zips", "notes.txt"), "x");
    @test GdeltSDK._odd_backup_names(dir) == ["20261301000000.gkg.csv.zip"]

    @test GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = DateTime(2026, 11, 8, 0, 0, 1)) == [name]
    @test isfile(backup) == false
    @test isfile(odd) == true
    @test isfile(joinpath(dir, "raw_zips", "notes.txt")) == true

    # the matching rows are never deleted -
    @test isfile(saved) == true

    # a backup that another filter version processed is kept -
    other = GdeltFilters(TEST_FILTERS.keywords, TEST_FILTERS.themes, "otherversion", UInt8[]);
    later = "20261101001500.gkg.csv.zip";
    GdeltSDK._store_batch!(zip_of(gkg_row(url = "nfl") * "\n"), later, other, dir);
    @test isempty(GdeltSDK._prune_backups!(dir, TEST_FILTERS; now_utc = DateTime(2026, 12, 1))) == true

    # a data folder with no backups -
    @test isempty(GdeltSDK._prune_backups!(mktempdir(), TEST_FILTERS; now_utc = DateTime(2026, 12, 1))) == true
    @test isempty(GdeltSDK._odd_backup_names(mktempdir())) == true
end

@testset "recorder: the checkpoint and the list of missing batches" begin

    dir = mktempdir();
    path = joinpath(dir, "state", "last_batch.txt");

    # no checkpoint yet -
    @test isnothing(GdeltSDK._load_checkpoint(dir)) == true

    GdeltSDK._save_checkpoint!(dir, "20261101001500.gkg.csv.zip");
    @test read(path, String) == "20261101001500.gkg.csv.zip\n"
    @test GdeltSDK._load_checkpoint(dir) == "20261101001500.gkg.csv.zip"

    # saving over a checkpoint replaces the name and leaves no temporary file -
    GdeltSDK._save_checkpoint!(dir, "20261101003000.gkg.csv.zip");
    @test GdeltSDK._load_checkpoint(dir) == "20261101003000.gkg.csv.zip"
    @test isempty(part_files(dir)) == true

    # a checkpoint that is not a batch name, or whose 14 digits are not a date,
    # halts with a message that names the file -
    for text ∈ ["garbage\n", "20261301000000.gkg.csv.zip\n", ""]
        write(path, text);
        @test_throws GdeltRecorderHalt GdeltSDK._load_checkpoint(dir)
        message = "";
        try
            GdeltSDK._load_checkpoint(dir);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin(path, message) == true
    end

    # a batch is written to the list of missing batches once -
    missing_path = joinpath(dir, "state", "missing_batches.txt");
    GdeltSDK._note_missing!(dir, "20261101000000.gkg.csv.zip HTTP status 404");
    GdeltSDK._note_missing!(dir, "20261101000000.gkg.csv.zip HTTP status 404");
    lines = readlines(missing_path);
    @test length(lines) == 1
    @test endswith(lines[1], " 20261101000000.gkg.csv.zip HTTP status 404") == true
    @test isnothing(match(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z ", lines[1])) == false
    GdeltSDK._note_missing!(dir, "20261101001500.gkg.csv.zip HTTP status 404");
    @test length(readlines(missing_path)) == 2
end

@testset "recorder: the log" begin

    dir = mktempdir();
    redirect_stdout(devnull) do
        GdeltSDK._log_line(dir, "INFO", "first");
        GdeltSDK._log_line(dir, "WARN", "second");
    end
    lines = readlines(joinpath(dir, "logs", "recorder.log"));
    @test length(lines) == 2
    @test endswith(lines[1], "Z INFO first") == true
    @test endswith(lines[2], "Z WARN second") == true
end

@testset "recorder: one recorder per data folder" begin

    dir = mktempdir();
    path = joinpath(dir, "state", "recorder.pid");

    # the lock is a file that holds the process id, and releasing the lock removes the file -
    lock = GdeltSDK._claim_lock!(dir);
    @test startswith(read(path, String), string(getpid())) == true
    GdeltSDK._release_lock!(lock);
    @test isfile(path) == false
    GdeltSDK._release_lock!(lock);

    # a lock file that a process which is gone left behind is replaced -
    write(path, "99999999\n");
    lock = GdeltSDK._claim_lock!(dir);
    @test startswith(read(path, String), string(getpid())) == true
    GdeltSDK._release_lock!(lock);

    # another process holds the lock: the claim halts, names that process, and leaves the file alone -
    script = "using FileWatching; lock = FileWatching.Pidfile.mkpidlock(ARGS[1]); " *
        "println(\"locked\"); flush(stdout); sleep(120)";
    holder = open(ignorestatus(`$(Base.julia_cmd()) --startup-file=no -e $script $path`), "r");
    try
        @test readline(holder) == "locked"
        held = read(path, String);
        @test_throws GdeltRecorderHalt GdeltSDK._claim_lock!(dir)
        message = "";
        try
            GdeltSDK._claim_lock!(dir);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin("process $(getpid(holder))", message) == true
        @test read(path, String) == held
    finally
        kill(holder, Base.SIGKILL);
        wait(holder);
    end

    # the holder was killed and its file is still there: the next claim takes the lock -
    @test isfile(path) == true
    lock = GdeltSDK._claim_lock!(dir);
    @test startswith(read(path, String), string(getpid())) == true
    GdeltSDK._release_lock!(lock);
end
