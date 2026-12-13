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
        if Sys.isunix()
            # A PID-only recorder from an older version may be suspended indefinitely -
            run(`kill -STOP $(getpid(holder))`);
            run(`touch -t 200001010000 $path`);
        end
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

# the pretend GDELT, and the helper that runs a recorder against it -
include("recorder_server.jl");

"""
    test_filters() -> GdeltFilters

The filters of `FILTER_TEXT`, read from a file as the recorder reads them.
"""
function test_filters()::GdeltFilters

    path = joinpath(mktempdir(), "filters.toml");
    write(path, FILTER_TEXT);

    return GdeltSDK._load_filters(path);
end

@testset "recorder: the batches after the checkpoint" begin

    latest = batch_file(S[5]);

    # nothing after the newest batch, and one batch per 15-minute slot before it -
    @test GdeltSDK._pending_batches(latest, latest, 672) == String[]
    @test GdeltSDK._pending_batch_count(latest, latest) == 0
    @test GdeltSDK._pending_batches(batch_file(S[4]), latest, 672) == [latest]
    @test GdeltSDK._pending_batches(batch_file(S[3]), latest, 672) == [batch_file(S[4]), latest]
    @test GdeltSDK._pending_batch_count(batch_file(S[1]), latest) == 4

    # across midnight -
    @test GdeltSDK._pending_batches("20261031234500.gkg.csv.zip", "20261101001500.gkg.csv.zip", 672) ==
        ["20261101000000.gkg.csv.zip", "20261101001500.gkg.csv.zip"]

    # a checkpoint that is off the 15-minute grid: every slot after the checkpoint is pending -
    @test GdeltSDK._pending_batches("20261101000700.gkg.csv.zip", latest, 672) ==
        [batch_file(S[2]), batch_file(S[3]), batch_file(S[4]), latest]
    @test GdeltSDK._pending_batch_count("20261101000700.gkg.csv.zip", latest) == 4

    # a newest batch that is off the grid is pending too, after the slots before it -
    @test GdeltSDK._pending_batches(batch_file(S[1]), "20261101003700.gkg.csv.zip", 672) ==
        [batch_file(S[2]), batch_file(S[3]), "20261101003700.gkg.csv.zip"]
    @test GdeltSDK._pending_batches(batch_file(S[1]), "20261101000700.gkg.csv.zip", 672) ==
        ["20261101000700.gkg.csv.zip"]

    # a checkpoint that is later than the newest batch -
    @test GdeltSDK._pending_batches(latest, batch_file(S[3]), 672) == String[]
    @test GdeltSDK._pending_batch_count(latest, batch_file(S[3])) == 0

    # the limit keeps the newest batches -
    @test GdeltSDK._pending_batches(batch_file(S[1]), latest, 2) == [batch_file(S[4]), latest]

    # the first checkpoint of a data folder: the slot before the newest batch,
    # so that the newest batch is the one pending batch, on the grid or off it -
    @test GdeltSDK._slot_before(latest) == batch_file(S[4])
    @test GdeltSDK._slot_before("20261101003700.gkg.csv.zip") == batch_file(S[3])
    @test GdeltSDK._pending_batches(GdeltSDK._slot_before(latest), latest, 672) == [latest]
    @test GdeltSDK._pending_batches(GdeltSDK._slot_before("20261101003700.gkg.csv.zip"),
        "20261101003700.gkg.csv.zip", 672) == ["20261101003700.gkg.csv.zip"]

    # a very old checkpoint: the count is arithmetic, and only the names inside the limit are built -
    ancient = "19790101000000.gkg.csv.zip";
    slots = Dates.value(DateTime(2026, 11, 1, 1) - DateTime(1979, 1, 1)) ÷ (15 * 60 * 1000);
    @test GdeltSDK._pending_batch_count(ancient, latest) == slots
    @test GdeltSDK._pending_batches(ancient, latest, 2) == [batch_file(S[4]), latest]
    @test (@allocated GdeltSDK._pending_batches(ancient, latest, 2)) < 100_000
end

@testset "recorder: the settings file" begin

    root = mktempdir();
    path = joinpath(root, "settings.toml");

    # no file -
    @test occursin(path, halt_reason(() -> GdeltSDK._load_settings(path, root))) == true

    # an empty file gives the defaults -
    write(path, "");
    settings = GdeltSDK._load_settings(path, root);
    @test settings isa GdeltRecorderSettings
    @test settings.data_dir == joinpath(root, "data")
    @test (settings.poll_seconds, settings.max_catchup_batches) == (60.0, 672)
    @test (settings.warn_free_gb, settings.stop_free_gb) == (10.0, 2.0)

    # a relative data folder starts at the root, and an absolute data folder is used as it is -
    write(path, "data_dir = \"out\"\npoll_seconds = 30\nwarn_free_gb = 5.5\nstop_free_gb = 1\n");
    settings = GdeltSDK._load_settings(path, root);
    @test settings.data_dir == joinpath(root, "out")
    @test (settings.poll_seconds, settings.warn_free_gb, settings.stop_free_gb) == (30.0, 5.5, 1.0)
    elsewhere = mktempdir();
    write(path, "data_dir = $(repr(elsewhere))\n");
    @test GdeltSDK._load_settings(path, root).data_dir == elsewhere

    # a catch-up limit below 1 becomes 1 -
    write(path, "max_catchup_batches = 0\n");
    @test GdeltSDK._load_settings(path, root).max_catchup_batches == 1

    # a value that would switch a safeguard off halts, and the reason names the file and the key -
    for (text, key) ∈ [("poll_seconds = 0\n", "poll_seconds"), ("poll_seconds = 0.5\n", "poll_seconds"),
        ("poll_seconds = \"fast\"\n", "poll_seconds"), ("poll_seconds = nan\n", "poll_seconds"),
        ("poll_seconds = inf\n", "poll_seconds"), ("poll_seconds = true\n", "poll_seconds"),
        ("stop_free_gb = nan\n", "stop_free_gb"), ("stop_free_gb = \"two\"\n", "stop_free_gb"),
        ("stop_free_gb = -0.5\n", "stop_free_gb"), ("warn_free_gb = -1\n", "warn_free_gb"),
        ("warn_free_gb = inf\n", "warn_free_gb"), ("max_catchup_batches = 1.5\n", "max_catchup_batches"),
        ("max_catchup_batches = \"all\"\n", "max_catchup_batches"), ("data_dir = 5\n", "data_dir"),
        ("data_dir = \"\"\n", "data_dir"), ("pol_seconds = 30\n", "pol_seconds")]
        write(path, text);
        reason = halt_reason(() -> GdeltSDK._load_settings(path, root));
        @test occursin(path, reason) == true
        @test occursin("`$(key)`", reason) == true
    end

    # a file that is not TOML -
    write(path, "poll_seconds = [\n");
    @test occursin(path, halt_reason(() -> GdeltSDK._load_settings(path, root))) == true
end

@testset "recorder: connecting" begin

    # connecting reads the two files of config/, makes no request, and writes no file -
    dir = joinpath(mktempdir(), "data");
    root = fake_root(dir);
    recorder = connect_recorder(root);
    @test recorder isa GdeltRecorder
    @test recorder.settings.data_dir == dir
    @test recorder.filters.version == FILTER_VERSION
    @test recorder.client.data_base_url == GDELT_DATA_BASE_URL
    @test recorder.running == false
    @test isdir(dir) == false

    # no settings file: the halt is written as a heartbeat to data/ under the root,
    # over the heartbeat of an earlier run, so that the watchdog reports the halt -
    root = mktempdir();
    mkpath(joinpath(root, "data", "state"));
    write(joinpath(root, "data", "state", "heartbeat.toml"), "state = \"finished\"\nunix = 1.0\n");
    @test occursin("settings.toml", halt_reason(() -> connect_recorder(root))) == true
    beat = read_beat(joinpath(root, "data"));
    @test beat["state"] == "halted"
    @test occursin("settings.toml", beat["reason"]) == true

    # a filter file with nothing to search for, and no filter file: the heartbeat
    # goes to the data folder of the settings -
    dir = mktempdir();
    root = fake_root(dir);
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n");
    @test occursin("filters.toml", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(dir)["state"] == "halted"
    rm(joinpath(dir, "state", "heartbeat.toml"));
    rm(joinpath(root, "config", "filters.toml"));
    @test occursin("filters.toml", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(dir)["state"] == "halted"

    # a recorder that runs holds the data folder: the heartbeat belongs to that recorder, and stays -
    lock = GdeltSDK._claim_lock!(dir);
    write(joinpath(dir, "state", "heartbeat.toml"), "state = \"waiting\"\nunix = 1.0\n");
    @test_throws GdeltRecorderHalt connect_recorder(root)
    @test read_beat(dir)["state"] == "waiting"
    GdeltSDK._release_lock!(lock);
end

@testset "recorder: the heartbeat file" begin

    dir = mktempdir();
    GdeltSDK._write_heartbeat!(dir, Dict{String,Any}("state" => "waiting", "behind" => nothing,
        "counters" => Dict{String,Any}("a" => 1)));
    beat = read_beat(dir);
    @test beat["state"] == "waiting"
    @test beat["counters"]["a"] == 1
    @test haskey(beat, "behind") == false
    @test beat["pid"] == getpid()
    @test abs(beat["unix"] - time()) < 60
    @test isnothing(match(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$", beat["time"])) == false
    @test isempty(part_files(dir)) == true
end

@testset "recorder: the first run starts with the newest batch" begin

    dir = mktempdir();
    fake = FakeGdelt(S, S[5]);
    run = run_fake(dir, fake);

    # the newest batch is saved, and no older batch -
    @test isfile(meta_file(dir, S[5])) == true
    @test isfile(meta_file(dir, S[4])) == false
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
    @test occursin("No checkpoint yet: starting with $(batch_file(S[5]))", log_of(dir)) == true
    @test run.waits == [10.0]

    # the newest batch is checked against GDELT's list, and the time of the download is the clock's -
    info = TOML.parsefile(meta_file(dir, S[5]));
    @test info["md5_verified"] == true
    @test info["downloaded_at_utc"] == "2026-11-01T01:05:00Z"

    # the filter file of the version is kept beside the matches -
    @test read(joinpath(dir, "matches", FILTER_VERSION, "filters.toml"), String) == FILTER_TEXT

    # the list was read once and the zip once, from the host of the client -
    @test fake.asked == ["lastupdate.txt", batch_file(S[5])]

    # the heartbeat while the recorder waits for the next cycle -
    beat = run.beats[1];
    @test beat["state"] == "waiting"
    @test beat["pid"] == getpid()
    @test beat["behind_batches"] == 0
    @test beat["latest_available"] == batch_file(S[5])
    @test beat["latest_done"] == batch_file(S[5])
    @test beat["failures"] == 0
    @test beat["free_gb"] == 100.0

    # the free space of the heartbeat has one decimal -
    run.recorder.free_space = (path::String) -> 15097270620160;
    @test GdeltSDK._heartbeat_fields(run.recorder, "waiting", nothing)["free_gb"] == 15097.3
    @test beat["filter_version"] == FILTER_VERSION
    @test beat["counters"]["cycles"] == 1
    @test beat["counters"]["batches_saved"] == 1
    @test beat["counters"]["rows_total"] == 2
    @test beat["counters"]["rows_matched"] == 1
    @test beat["counters"]["rows_malformed"] == 0
    @test abs(beat["last_saved_unix"] - time()) < 60

    # the run was stopped: the last heartbeat says so, and the lock is free -
    @test read_beat(dir)["state"] == "stopped"
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false
    @test run.recorder.running == false
    @test run.recorder.batches_saved == 1
end

@testset "recorder: catching up after a stop" begin

    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[1]));
    run = run_fake(dir, FakeGdelt(S, S[5]));

    for stamp ∈ S[2:5]
        @test isfile(meta_file(dir, stamp)) == true
    end
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
    @test occursin("Catching up: 4 batches", log_of(dir)) == true

    # only the newest batch is in GDELT's list, so only the newest batch is checked against the list -
    @test TOML.parsefile(meta_file(dir, S[2]))["md5_verified"] == false
    @test TOML.parsefile(meta_file(dir, S[5]))["md5_verified"] == true

    @test run.beats[1]["counters"]["batches_saved"] == 4
    @test run.beats[1]["behind_batches"] == 0
end

@testset "recorder: nothing new to record" begin

    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    run = run_fake(dir, fake; pauses = 2);

    @test run.waits == [10.0, 10.0]
    @test run.beats[2]["counters"]["cycles"] == 2
    @test run.beats[2]["counters"]["batches_saved"] == 1

    # the list is read every cycle, and the zip once -
    @test asked_for(fake, "lastupdate.txt") == 2
    @test asked_for(fake, batch_file(S[5])) == 1
end

@testset "recorder: GDELT cannot be reached, then answers again" begin

    # every request fails with no answer for six cycles -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    fake.down = true;
    function back_after_six(number::Int)::Nothing
        if (number == 6)
            fake.down = false;
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 7, on_pause = back_after_six);

    # the wait doubles from 30 seconds to 5 minutes, and is 10 seconds again after a cycle that worked -
    @test run.waits == [30.0, 60.0, 120.0, 240.0, 300.0, 300.0, 10.0]
    @test run.beats[2]["state"] == "retrying"
    @test run.beats[2]["failures"] == 2
    @test occursin("no response", log_of(dir)) == true

    # no batch is recorded as missing during the outage, and the batch is saved after it -
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test isfile(meta_file(dir, S[5])) == true
    @test run.beats[7]["state"] == "waiting"
    @test run.beats[7]["failures"] == 0
    @test run.beats[7]["counters"]["batches_given_up"] == 0
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])

    # the list answers, and the connection of the zip breaks for ten cycles. A
    # failure with no HTTP status never counts against the batch -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    push!(fake.drop, batch_file(S[5]));
    function whole_after_ten(number::Int)::Nothing
        if (number == 10)
            empty!(fake.drop);
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 11, on_pause = whole_after_ten);

    @test run.beats[10]["state"] == "retrying"
    @test run.beats[10]["latest_done"] == batch_file(S[4])
    @test run.beats[10]["counters"]["batches_given_up"] == 0
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test asked_for(fake, batch_file(S[5])) == 11
    @test isfile(meta_file(dir, S[5])) == true
    @test run.beats[11]["counters"]["batches_saved"] == 1
end

@testset "recorder: an older batch that GDELT does not have is given up" begin

    # the clock of the recorder says a day after the batches, so no batch is late -
    function a_day_later(recorder::GdeltRecorder)::Nothing
        recorder.clock = FakeClock(DateTime(2026, 11, 2, 1, 5));
        return nothing;
    end

    # GDELT has no batch S[3]: two cycles with HTTP 404, then the recorder moves on -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[1]));
    fake = FakeGdelt([S[1], S[2], S[4], S[5]], S[5]);
    run = run_fake(dir, fake; pauses = 2, prepare = a_day_later);

    @test run.waits == [30.0, 10.0]
    @test isfile(meta_file(dir, S[2])) == true
    @test isfile(meta_file(dir, S[3])) == false
    @test isfile(meta_file(dir, S[4])) == true
    @test isfile(meta_file(dir, S[5])) == true
    @test occursin(S[3], read(joinpath(dir, "state", "missing_batches.txt"), String)) == true
    @test occursin("Giving up on batch $(batch_file(S[3]))", log_of(dir)) == true
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
    @test run.beats[1]["counters"]["batches_given_up"] == 0
    @test run.beats[2]["counters"]["batches_saved"] == 3
    @test run.beats[2]["counters"]["batches_given_up"] == 1
    @test asked_for(fake, batch_file(S[3])) == 2

    # a cycle with HTTP 503 does not count toward the two cycles with HTTP 404 -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
    fake = FakeGdelt([S[4], S[5]], S[5]);
    fake.status[batch_file(S[3])] = 503;
    function gone_after_one(number::Int)::Nothing
        if (number == 1)
            delete!(fake.status, batch_file(S[3]));
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 3, on_pause = gone_after_one, prepare = a_day_later);

    @test run.waits == [30.0, 60.0, 10.0]
    @test run.beats[2]["counters"]["batches_given_up"] == 0
    @test run.beats[3]["counters"]["batches_given_up"] == 1
    @test asked_for(fake, batch_file(S[3])) == 3
end

@testset "recorder: a batch that GDELT lists before it has the file is waited for" begin

    # the clock of the test recorder says 01:05, five minutes after S[5], the
    # newest batch of GDELT's list. GDELT answers HTTP 404 for the file of
    # S[3], a batch of the last six hours, in two cycles. The batch is late,
    # and not missing: the recorder asks again, and saves the batches in their order -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
    fake = FakeGdelt(S[3:5], S[5]);
    fake.status[batch_file(S[3])] = 404;
    function arrives_after_two(number::Int)::Nothing
        if (number == 2)
            delete!(fake.status, batch_file(S[3]));
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 3, on_pause = arrives_after_two);

    @test run.waits == [30.0, 60.0, 10.0]
    @test run.beats[2]["state"] == "retrying"
    @test run.beats[2]["counters"]["batches_saved"] == 0
    @test run.beats[2]["counters"]["batches_given_up"] == 0
    @test run.beats[3]["counters"]["batches_saved"] == 3
    @test run.beats[3]["counters"]["batches_given_up"] == 0
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test asked_for(fake, batch_file(S[3])) == 3
    @test asked_for(fake, batch_file(S[4])) == 1
    @test isempty(run.recorder.not_found) == true
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
    @test occursin("Batch $(batch_file(S[3])) is not at GDELT yet (HTTP 404)", log_of(dir)) == true
    @test occursin("until 2026-11-01T06:30:00Z", log_of(dir)) == true
    @test occursin("gives up", log_of(dir)) == false

    # the newest batch of GDELT's list stays away for nine cycles, and the recorder still waits for the batch -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    fake.status[batch_file(S[5])] = 404;
    run = run_fake(dir, fake; pauses = 9);

    @test run.waits == [30.0, 60.0, 120.0, 240.0, 300.0, 300.0, 300.0, 300.0, 300.0]
    @test run.beats[9]["counters"]["batches_given_up"] == 0
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test isempty(run.recorder.problems) == true
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])

    # one second before six hours after the time of S[3], the batch is still late -
    function almost_six_hours(recorder::GdeltRecorder)::Nothing
        recorder.clock = FakeClock(DateTime(2026, 11, 1, 6, 29, 59));
        return nothing;
    end
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
    fake = FakeGdelt(S[4:5], S[5]);
    run = run_fake(dir, fake; pauses = 2, prepare = almost_six_hours);

    @test run.waits == [30.0, 60.0]
    @test run.beats[2]["counters"]["batches_given_up"] == 0
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false

    # six hours after the time of S[3], HTTP 404 means that GDELT does not have
    # the batch: two cycles, and the recorder moves on -
    function six_hours(recorder::GdeltRecorder)::Nothing
        recorder.clock = FakeClock(DateTime(2026, 11, 1, 6, 30));
        return nothing;
    end
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
    fake = FakeGdelt(S[4:5], S[5]);
    run = run_fake(dir, fake; pauses = 2, prepare = six_hours);

    @test run.waits == [30.0, 10.0]
    @test run.beats[2]["counters"]["batches_given_up"] == 1
    @test run.beats[2]["counters"]["batches_saved"] == 2
    @test occursin(S[3], read(joinpath(dir, "state", "missing_batches.txt"), String)) == true
end

@testset "recorder: more missed batches than the catch-up limit" begin

    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[1]));
    fake = FakeGdelt(S, S[5]);
    run = run_fake(dir, fake; catchup = 2);

    # the two newest batches are recorded, and the two before them are written down as missing -
    @test isfile(meta_file(dir, S[2])) == false
    @test isfile(meta_file(dir, S[3])) == false
    @test isfile(meta_file(dir, S[4])) == true
    @test isfile(meta_file(dir, S[5])) == true
    @test asked_for(fake, batch_file(S[2])) == 0
    @test asked_for(fake, batch_file(S[3])) == 0
    missing_text = read(joinpath(dir, "state", "missing_batches.txt"), String);
    @test occursin("2 batches from $(batch_file(S[2])) to $(batch_file(S[3]))", missing_text) == true
    @test run.beats[1]["counters"]["batches_saved"] == 2
    @test run.beats[1]["counters"]["batches_given_up"] == 2
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
end

@testset "recorder: the newest batch is checked against GDELT's list" begin

    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    fake.wrong_hash = true;
    run = run_fake(dir, fake; pauses = 2);

    @test run.waits == [30.0, 60.0]
    @test isfile(meta_file(dir, S[5])) == false
    @test isfile(joinpath(dir, "raw_zips", batch_file(S[5]))) == false
    @test occursin("MD5 hash", log_of(dir)) == true
    @test run.beats[2]["state"] == "retrying"
    @test run.beats[2]["counters"]["batches_saved"] == 0

    # the checkpoint names the slot before the newest batch, so the newest batch stays pending -
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])
    @test run.beats[2]["behind_batches"] == 1
end

@testset "recorder: a first batch that fails is not forgotten when GDELT lists the next batch" begin

    # no checkpoint. The list gives a wrong hash for the newest batch, S[4], and
    # then moves on to S[5] -
    dir = mktempdir();
    fake = FakeGdelt(S[4:5], S[4]);
    fake.wrong_hash = true;
    function list_moves_on(number::Int)::Nothing
        if (number == 1)
            fake.newest = batch_file(S[5]);
            fake.wrong_hash = false;
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 8, on_pause = list_moves_on);

    # both batches are pending in the second cycle -
    @test run.beats[2]["behind_batches"] == 2

    # the hash that the list gave for S[4] is remembered after the list has moved
    # on: the same bytes are refused in every cycle, one request per cycle -
    @test run.waits == [30.0, 60.0, 120.0, 240.0, 300.0, 300.0, 300.0, 10.0]
    @test asked_for(fake, batch_file(S[4])) == 8
    @test run.beats[7]["counters"]["batches_given_up"] == 0

    # after eight cycles the recorder gives up on S[4], writes the batch down as missing, and records S[5] -
    @test run.beats[8]["counters"]["batches_given_up"] == 1
    @test run.beats[8]["counters"]["batches_saved"] == 1
    @test isfile(meta_file(dir, S[4])) == false
    @test isfile(meta_file(dir, S[5])) == true
    @test occursin(batch_file(S[4]), read(joinpath(dir, "state", "missing_batches.txt"), String)) == true
end

@testset "recorder: a batch that is on disk is finished without a request" begin

    # a recorder that stopped after the gzip and before the description leaves
    # the backup zip, the gzip, and no description -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    GdeltSDK._store_batch!(fake.zips[batch_file(S[5])], batch_file(S[5]), test_filters(), dir);
    rm(meta_file(dir, S[5]));
    fake.status[batch_file(S[5])] = 404;
    run = run_fake(dir, fake);

    @test asked_for(fake, batch_file(S[5])) == 0
    @test isfile(meta_file(dir, S[5])) == true
    @test run.beats[1]["counters"]["batches_saved"] == 1
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])

    # the bytes of the backup are the bytes of GDELT's list, so the check holds for the backup too -
    @test TOML.parsefile(meta_file(dir, S[5]))["md5_verified"] == true

    # a recorder that stopped after the description and before the checkpoint
    # leaves a complete batch, which is counted and not downloaded again -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    GdeltSDK._store_batch!(fake.zips[batch_file(S[5])], batch_file(S[5]), test_filters(), dir);
    fake.status[batch_file(S[5])] = 404;
    run = run_fake(dir, fake);

    @test asked_for(fake, batch_file(S[5])) == 0
    @test run.beats[1]["counters"]["batches_repeat"] == 1
    @test run.beats[1]["counters"]["batches_saved"] == 0
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
    @test occursin("already saved", log_of(dir)) == true
end

@testset "recorder: the disk and the deadline are checked before each batch" begin

    # the free space drops under the stop limit while the second of four batches downloads -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[1]));
    fake = FakeGdelt(S, S[5]);
    disk = FakeDisk(100e9);
    function disk_fills(name::String)::Nothing
        if (name == batch_file(S[3]))
            disk.free = 1e9;
        end
        return nothing;
    end
    fake.hook = disk_fills;
    function use_disk(recorder::GdeltRecorder)::Nothing
        recorder.free_space = disk;
        return nothing;
    end
    reason = halt_reason(() -> run_fake(dir, fake; prepare = use_disk));

    @test occursin("GB free", reason) == true
    @test isfile(meta_file(dir, S[3])) == true
    @test isfile(meta_file(dir, S[4])) == false
    @test asked_for(fake, batch_file(S[4])) == 0
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[3])
    @test read_beat(dir)["state"] == "halted"
    @test occursin("GB free", read_beat(dir)["reason"]) == true
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false

    # a disk that is nearly full halts the recorder before the first request -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    function small_disk(recorder::GdeltRecorder)::Nothing
        recorder.free_space = FakeDisk(1e9);
        return nothing;
    end
    @test_throws GdeltRecorderHalt run_fake(dir, fake; prepare = small_disk)
    @test isempty(fake.asked) == true
    @test read_beat(dir)["state"] == "halted"

    # a disk under the warning limit is a line in the log, and the recorder goes on -
    dir = mktempdir();
    function low_disk(recorder::GdeltRecorder)::Nothing
        recorder.free_space = FakeDisk(5e9);
        return nothing;
    end
    run_fake(dir, FakeGdelt(S[5:5], S[5]); prepare = low_disk);
    @test occursin("WARN Disk space is low: 5.0 GB free", log_of(dir)) == true
    @test isfile(meta_file(dir, S[5])) == true

    # a run of 600 seconds whose time is up while the second of four batches downloads -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[1]));
    fake = FakeGdelt(S, S[5]);
    clock = FakeClock(DateTime(2026, 11, 1, 1, 5));
    function time_passes(name::String)::Nothing
        if (name == batch_file(S[3]))
            clock.now = clock.now + Second(1000);
        end
        return nothing;
    end
    fake.hook = time_passes;
    function use_clock(recorder::GdeltRecorder)::Nothing
        recorder.clock = clock;
        return nothing;
    end
    run = run_fake(dir, fake; prepare = use_clock, duration_seconds = 600);

    @test isfile(meta_file(dir, S[3])) == true
    @test isfile(meta_file(dir, S[4])) == false
    @test asked_for(fake, batch_file(S[4])) == 0
    @test isempty(run.waits) == true
    @test read_beat(dir)["state"] == "finished"
    @test occursin("Recorder finished", log_of(dir)) == true

    # a run of zero seconds starts, makes no request, and finishes -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    run_fake(dir, fake; duration_seconds = 0);
    @test isempty(fake.asked) == true
    @test read_beat(dir)["state"] == "finished"
end

@testset "recorder: the heartbeat is rewritten during a long download" begin

    # the zip takes 1.5 seconds, and the heartbeat is due every 0.2 seconds -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    fake.delay[batch_file(S[5])] = 1.5;
    seen = Dict{String,Any}[];
    function look_at_heartbeat(name::String)::Nothing
        if (name == batch_file(S[5]))
            beat = read_beat(dir);
            beat["age"] = time() - beat["unix"];
            push!(seen, beat);
        end
        return nothing;
    end
    fake.hook = look_at_heartbeat;
    function beat_often(recorder::GdeltRecorder)::Nothing
        recorder.heartbeat_seconds = 0.2;
        return nothing;
    end
    run_fake(dir, fake; prepare = beat_often);

    @test length(seen) == 1
    @test seen[1]["state"] == "working"
    @test seen[1]["age"] < 1.0
end

@testset "recorder: the heartbeat task does not write over a newer heartbeat" begin

    # a disk that takes 0.3 seconds to answer keeps the record loop inside the
    # writing of a heartbeat, while the heartbeat task comes due and waits its turn -
    dir = mktempdir();
    recorder = fake_recorder(dir, "http://127.0.0.1:1");
    function slow_disk(path::AbstractString)::Float64
        sleep(0.3);
        return 100e9;
    end
    recorder.free_space = slow_disk;
    recorder.running = true;
    timer = Timer(0.05; interval = 0.05);
    task = @async GdeltSDK._beat_loop(recorder, timer);

    # the last heartbeat of the record loop -
    GdeltSDK._publish_heartbeat!(recorder, "waiting");
    recorder.running = false;
    GdeltSDK._publish_heartbeat!(recorder, "stopped");
    close(timer);
    wait(task);
    @test read_beat(dir)["state"] == "stopped"
    @test recorder.state == "stopped"

    # a heartbeat of the task carries the state of the moment it is written -
    recorder.running = true;
    timer = Timer(0.05; interval = 0.05);
    task = @async GdeltSDK._beat_loop(recorder, timer);
    GdeltSDK._publish_heartbeat!(recorder, "working");
    GdeltSDK._publish_heartbeat!(recorder, "waiting");
    sleep(1.0);
    @test read_beat(dir)["state"] == "waiting"

    # Control+C arrives in whichever task waited last, and that can be the
    # heartbeat task. The task asks the record loop to stop, and goes on -
    @test recorder.stop_requested == false
    schedule(task, InterruptException(); error = true);
    sleep(0.5);
    @test recorder.stop_requested == true
    @test istaskdone(task) == false

    # closing the timer ends the task -
    recorder.running = false;
    close(timer);
    wait(task);
    @test istaskfailed(task) == false
end

@testset "recorder: Control+C in the heartbeat task stops the run" begin

    dir = mktempdir();
    held = GdeltRecorder[];
    function keep(recorder::GdeltRecorder)::Nothing
        push!(held, recorder);
        return nothing;
    end
    function interrupt_heartbeat_task(number::Int)::Nothing
        if (number == 1)
            schedule(held[1].beat_task, InterruptException(); error = true);
            yield();
        end
        return nothing;
    end
    run = run_fake(dir, FakeGdelt(S[5:5], S[5]); pauses = 5, prepare = keep, on_pause = interrupt_heartbeat_task);

    @test run.waits == [10.0]
    @test read_beat(dir)["state"] == "stopped"
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false
    @test istaskdone(run.recorder.beat_task) == true
    @test istaskfailed(run.recorder.beat_task) == false
end

@testset "recorder: the Julia process exits while the recorder runs" begin

    # kill ends a Julia process without an exception, and Julia calls the exit
    # functions on the way out. A recorder that does not run has nothing to do there -
    dir = mktempdir();
    recorder = fake_recorder(dir, "http://127.0.0.1:1");
    GdeltSDK._stop_at_exit!(recorder);
    @test isfile(joinpath(dir, "state", "heartbeat.toml")) == false

    # a recorder that runs writes the heartbeat of a stopped run -
    recorder.lock = GdeltSDK._claim_lock!(dir);
    recorder.running = true;
    recorder.state = "working";

    # the exit function must not wait. Julia runs it on top of the task that
    # the signal interrupted, and a wait hands the process back to the record
    # loop in the middle of the exit. A task that is ready to run shows a wait:
    # the task runs as soon as the exit function lets go -
    ran = Bool[];
    function note_that_it_ran()::Nothing
        push!(ran, true);
        return nothing;
    end
    other = @async note_that_it_ran();
    GdeltSDK._stop_at_exit!(recorder);
    @test isempty(ran) == true
    wait(other);

    @test read_beat(dir)["state"] == "stopped"
    @test recorder.running == false
    @test recorder.stop_requested == true
    @test occursin("INFO Stopped", log_of(dir)) == true

    # from here on the recorder writes no heartbeat: the heartbeat of the stopped run stays the last -
    @test recorder.exiting == true
    GdeltSDK._publish_heartbeat!(recorder, "waiting");
    @test read_beat(dir)["state"] == "stopped"

    # the exit function leaves the lock alone: Julia closes the lock, and
    # removes the lock file, at the end of the process. Here the test does it -
    @test isfile(joinpath(dir, "state", "recorder.pid")) == true
    GdeltSDK._release_lock!(recorder.lock);
    recorder.lock = nothing;
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false

    # record! registers the exit function once for a recorder -
    @test recorder.exit_hook_set == false
    run = run_fake(mktempdir(), FakeGdelt(S[5:5], S[5]));
    @test run.recorder.exit_hook_set == true
    @test run.recorder.exiting == false
end

"""
    exit_during_run(during_download::Bool) -> NamedTuple

Run a recorder against a pretend GDELT in a task, and do to the recorder what
the exit of the Julia process does: call the exit function of the recorder,
and then end what the record loop waits for with an error. With
`during_download`, the exit comes while the recorder downloads a zip, and the
connection breaks. Otherwise the exit comes while the recorder waits for its
next cycle, and the wait ends with an `EOFError`, as the `sleep` function does
when Julia closes its timer.

### Returns
- `NamedTuple`: with the fields `exiting` (whether the exit function ran), `done` (whether `record!` came back, a second after the exit function), `state` (the state of the last heartbeat), `locked` (whether the recorder still holds the lock), and `log` (the log of the recorder).
"""
function exit_during_run(during_download::Bool)::NamedTuple

    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    server, base_url = fake_server(fake);
    recorder = fake_recorder(dir, base_url);

    function exit_then_end_of_file(seconds::Real)::Nothing
        GdeltSDK._stop_at_exit!(recorder);
        throw(EOFError());
    end
    function exit_then_break(name::String)::Nothing
        if (name == batch_file(S[5]))
            GdeltSDK._stop_at_exit!(recorder);
        end
        return nothing;
    end
    if (during_download == true)
        fake.hook = exit_then_break;
        push!(fake.drop, batch_file(S[5]));
    else
        recorder.pause = exit_then_end_of_file;
    end

    task = nothing;
    exiting = false;
    done = false;
    try
        redirect_stdout(devnull) do
            task = @async record!(recorder);
            exiting = wait_until(() -> recorder.exiting, 30.0);
            sleep(1.0);
            done = istaskdone(task);
        end
    finally
        close(server);
    end

    result = (exiting = exiting, done = done, state = read_beat(dir)["state"],
        locked = (isnothing(recorder.lock) == false && isfile(joinpath(dir, "state", "recorder.pid")) == true),
        log = log_of(dir));

    # what the end of a real process does: the timer and the lock go -
    if (isnothing(recorder.beat_timer) == false)
        close(recorder.beat_timer);
    end
    if (isnothing(recorder.lock) == false)
        GdeltSDK._release_lock!(recorder.lock);
    end

    return result;
end

@testset "recorder: the record loop does nothing more once the process is exiting" begin

    # Julia closes every timer and every connection on its way out, and the
    # tasks that wait for them wake up with an error. The record loop must not
    # take that error for a crash or for an outage: the run ended as a stopped run -
    for during_download ∈ [false, true]
        result = exit_during_run(during_download);
        @test result.exiting == true
        @test result.done == false
        @test result.state == "stopped"
        @test result.locked == true
        @test occursin("INFO Stopped: the Julia process is exiting.", result.log) == true
        @test occursin("ERROR", result.log) == false
        @test occursin("WARN", result.log) == false
        @test endswith(rstrip(result.log), "last_batch=$(during_download ? "20261101004500.gkg.csv.zip" : batch_file(S[5]))") == true
    end
end

@testset "recorder: the time of the last saved batch" begin

    # giving up on a batch moves the checkpoint, and not the time of the last saved batch -
    dir = mktempdir();
    recorder = fake_recorder(dir, "http://127.0.0.1:1");
    recorder.last_saved_unix = 1000.0;
    recorder.last_batch_unix = 1000.0;
    redirect_stdout(devnull) do
        GdeltSDK._give_up!(recorder, batch_file(S[3]), "HTTP 404");
    end
    @test recorder.last_saved_unix == 1000.0
    @test recorder.last_batch_unix > 1000.0
    @test recorder.batches_given_up == 1
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[3])
    @test occursin("$(batch_file(S[3])) HTTP 404", read(joinpath(dir, "state", "missing_batches.txt"), String)) == true

    # a new run carries the time over from the heartbeat of the run before -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[5]));
    write(joinpath(dir, "state", "heartbeat.toml"), "state = \"stopped\"\nunix = 5.0\nlast_saved_unix = 1234.5\n");
    run = run_fake(dir, FakeGdelt(S[5:5], S[5]));
    @test run.beats[1]["last_saved_unix"] == 1234.5
    @test run.beats[1]["counters"]["batches_saved"] == 0
end

@testset "recorder: a bad zip is a problem with one batch, and a defect of the code is a crash" begin

    # a zip with two files is retried like any bad download -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    io = IOBuffer();
    writer = ZipWriter(io);
    zip_newfile(writer, "a.csv");
    write(writer, "x");
    zip_newfile(writer, "b.csv");
    write(writer, "y");
    close(writer);
    fake.zips[batch_file(S[5])] = take!(io);
    run = run_fake(dir, fake);
    @test run.beats[1]["state"] == "retrying"
    @test occursin("not a zip that can be read", log_of(dir)) == true
    @test isfile(meta_file(dir, S[5])) == false

    # every row with the wrong number of columns: GDELT changed the format, and the recorder halts -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    fake.zips[batch_file(S[5])] = zip_of("a\tb\n");
    @test occursin("format", halt_reason(() -> run_fake(dir, fake))) == true
    @test read_beat(dir)["state"] == "halted"
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])

    # an error that is not about the batch leaves record!, and no batch is written down as missing -
    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    function broken_clock()::DateTime
        error("the clock broke");
    end
    function break_clock(recorder::GdeltRecorder)::Nothing
        recorder.clock = broken_clock;
        return nothing;
    end
    @test_throws ErrorException run_fake(dir, fake; prepare = break_clock)
    beat = read_beat(dir);
    @test beat["state"] == "crashed"
    @test occursin("the clock broke", beat["reason"]) == true
    @test occursin("ERROR Crashed", log_of(dir)) == true
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false
end

@testset "recorder: GDELT's list of the newest files" begin

    # the English GKG zip of the list, with its size and its hash -
    fake = FakeGdelt(S[5:5], S[5]);
    server, base_url = fake_server(fake);
    try
        recorder = fake_recorder(mktempdir(), base_url);
        listing = GdeltSDK._latest_gkg(recorder);
        zip = fake.zips[batch_file(S[5])];
        @test listing == (name = batch_file(S[5]), size = length(zip), md5 = bytes2hex(md5(zip)))
    finally
        close(server);
    end

    # a list that names no English GKG zip -
    function list_without_gkg(request::HTTP.Request)::HTTP.Response
        return HTTP.Response(200, "1 abc http://data.gdeltproject.org/gdeltv2/20261101010000.export.CSV.zip\n");
    end
    server, base_url = start_server(list_without_gkg);
    try
        recorder = fake_recorder(mktempdir(), base_url);
        @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._latest_gkg(recorder)
    finally
        close(server);
    end
end

@testset "recorder: a checkpoint that is later than the newest batch" begin

    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, "20261101013000.gkg.csv.zip");
    fake = FakeGdelt(S[5:5], S[5]);
    run = run_fake(dir, fake; pauses = 2);

    # nothing is recorded, and the log says why, once -
    @test run.beats[2]["counters"]["batches_saved"] == 0
    @test run.beats[2]["behind_batches"] == 0
    @test asked_for(fake, batch_file(S[5])) == 0
    @test length(findall("is later than the newest batch", log_of(dir))) == 1
end

@testset "recorder: one recorder per data folder, and the ways a run ends" begin

    # a second recorder on a data folder that is held halts, and writes no file there -
    dir = mktempdir();
    lock = GdeltSDK._claim_lock!(dir);
    before = files_under(dir);
    fake = FakeGdelt(S[5:5], S[5]);
    @test occursin("process $(getpid())", halt_reason(() -> run_fake(dir, fake))) == true
    @test files_under(dir) == before
    @test isempty(fake.asked) == true
    GdeltSDK._release_lock!(lock);

    # Control+C ends the run in the ordinary way: record! returns, and the heartbeat says stopped -
    dir = mktempdir();
    function interrupt(seconds::Real)::Nothing
        throw(InterruptException());
    end
    function interrupt_at_wait(recorder::GdeltRecorder)::Nothing
        recorder.pause = interrupt;
        return nothing;
    end
    run = run_fake(dir, FakeGdelt(S[5:5], S[5]); prepare = interrupt_at_wait);
    @test run.recorder.running == false
    @test read_beat(dir)["state"] == "stopped"
    @test occursin("INFO Stopped", log_of(dir)) == true
    @test isfile(joinpath(dir, "state", "recorder.pid")) == false
    @test isfile(meta_file(dir, S[5])) == true

    # a recorder records once at a time -
    recorder = fake_recorder(mktempdir(), "http://127.0.0.1:1");
    recorder.running = true;
    @test_throws ArgumentError record!(recorder)
    @test_throws ArgumentError record_once!(recorder)

    # the length of a timed run is a number of seconds, zero or more -
    recorder.running = false;
    for seconds ∈ [-1, NaN, Inf]
        @test_throws ArgumentError record!(recorder; duration_seconds = seconds)
    end
    @test isdir(recorder.settings.data_dir) == false || isempty(files_under(recorder.settings.data_dir)) == true
end

@testset "recorder: recording the newest batch once" begin

    dir = mktempdir();
    fake = FakeGdelt(S[4:5], S[5]);
    held = Bool[];
    function look_at_lock(name::String)::Nothing
        push!(held, isfile(joinpath(dir, "state", "recorder.pid")));
        return nothing;
    end
    fake.hook = look_at_lock;
    server, base_url = fake_server(fake);
    try
        recorder = fake_recorder(dir, base_url);

        # the newest batch is saved in the data folder of the settings, under the lock -
        result = record_once!(recorder);
        @test result == (file = batch_file(S[5]), status = :saved, total = 2, matched = 1, malformed = 0)
        @test held == [true, true]
        @test isfile(joinpath(dir, "state", "recorder.pid")) == false
        @test TOML.parsefile(meta_file(dir, S[5]))["md5_verified"] == true
        @test read(joinpath(dir, "matches", FILTER_VERSION, "filters.toml"), String) == FILTER_TEXT

        # the checkpoint of the continuous recorder is not touched -
        @test isfile(joinpath(dir, "state", "last_batch.txt")) == false

        # a second call finds the batch complete -
        @test record_once!(recorder).status == :skipped
        @test asked_for(fake, batch_file(S[5])) == 1

        # a download that fails the check of GDELT's list is an error, and nothing is saved -
        fake.newest = batch_file(S[4]);
        fake.wrong_hash = true;
        failure = nothing;
        try
            record_once!(recorder);
        catch exception
            failure = exception;
        end
        @test failure isa GdeltError
        @test failure.status == 200
        @test failure.url == "$(base_url)/gdeltv2/$(batch_file(S[4]))"
        @test occursin("MD5 hash", failure.message) == true
        @test isfile(meta_file(dir, S[4])) == false
        @test isfile(joinpath(dir, "state", "recorder.pid")) == false

        # the disk limit of the settings holds -
        recorder.free_space = FakeDisk(1e9);
        @test occursin("GB free", halt_reason(() -> record_once!(recorder))) == true

        # a data folder that another recorder holds -
        recorder.free_space = FakeDisk(100e9);
        lock = GdeltSDK._claim_lock!(dir);
        @test_throws GdeltRecorderHalt record_once!(recorder)
        GdeltSDK._release_lock!(lock);
    finally
        close(server);
    end
end

"""
    check_heartbeat(dir::String, now_unix::Float64, fields::Dict{String,Any}; kwargs...) -> Tuple{Bool,Vector{String}}

Write `fields`, and nothing else, as the heartbeat of the data folder `dir`,
and return what `check_recorder` says about the data folder at the time `now_unix`.
"""
function check_heartbeat(dir::String, now_unix::Float64, fields::Dict{String,Any}; kwargs...)::Tuple{Bool,Vector{String}}

    GdeltSDK._write_atomic(GdeltSDK._heartbeat_path(dir), GdeltSDK._toml_text(fields));

    return check_recorder(dir; now_unix = now_unix, kwargs...);
end

"""
    has_line(lines::Vector{String}, text::String) -> Bool

Whether one of `lines` contains `text`.
"""
function has_line(lines::Vector{String}, text::String)::Bool

    for line ∈ lines
        if (occursin(text, line) == true)
            return true;
        end
    end

    return false;
end

@testset "recorder: the health check" begin

    dir = mktempdir();
    now_unix = 1_000_000.0;

    # no heartbeat -
    healthy, lines = check_recorder(dir; now_unix = now_unix);
    @test healthy == false
    @test has_line(lines, joinpath(dir, "state", "heartbeat.toml")) == true

    # a recorder that runs, with a fresh heartbeat and a batch saved 10 minutes ago -
    for state ∈ ["starting", "working", "waiting", "retrying"]
        healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => state,
            "unix" => now_unix - 5, "last_saved_unix" => now_unix - 600));
        @test healthy == true
        @test has_line(lines, "state            $(state)") == true
        @test has_line(lines, "last batch saved 10.0 minutes ago") == true
    end

    # a heartbeat that is too old: the recorder is dead or stuck -
    old_beat = Dict{String,Any}("state" => "waiting", "unix" => now_unix - 500, "last_saved_unix" => now_unix - 600);
    healthy, lines = check_heartbeat(dir, now_unix, old_beat);
    @test healthy == false
    @test has_line(lines, "dead or stuck") == true
    @test check_heartbeat(dir, now_unix, old_beat; stale_seconds = 600.0)[1] == true

    # no batch saved for over 45 minutes -
    slow_beat = Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5, "last_saved_unix" => now_unix - 3000);
    healthy, lines = check_heartbeat(dir, now_unix, slow_beat);
    @test healthy == false
    @test has_line(lines, "No batch was saved for 50.0 minutes") == true
    @test check_heartbeat(dir, now_unix, slow_beat; no_batch_seconds = 3600.0)[1] == true

    # a checkpoint that moved a minute ago is not a saved batch: the recorder
    # may have given up on every batch of the last 50 minutes -
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5,
        "last_batch_unix" => now_unix - 60, "last_saved_unix" => now_unix - 3000))[1] == false

    # a heartbeat with no last_saved_unix, as the recorder wrote it before this
    # package held the recorder, is judged by last_batch_unix -
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5,
        "last_batch_unix" => now_unix - 600))[1] == true
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5,
        "last_batch_unix" => now_unix - 3000))[1] == false

    # a recorder that runs and says nothing about its last batch -
    healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5));
    @test healthy == false
    @test has_line(lines, "last_saved_unix") == true
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5,
        "last_saved_unix" => "soon"))[1] == false

    # a run that ended on purpose is healthy at any age -
    for state ∈ ["stopped", "finished"]
        healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => state, "unix" => now_unix - 99999));
        @test healthy == true
        @test has_line(lines, "ended its run on purpose") == true
    end

    # a halt and a crash, with the reason -
    healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "halted", "unix" => now_unix - 5,
        "reason" => "Halted: Disk is full."));
    @test healthy == false
    @test has_line(lines, "Halted: Disk is full.") == true
    healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "crashed", "unix" => now_unix - 5,
        "reason" => "Crashed: MethodError"));
    @test healthy == false
    @test has_line(lines, "Crashed: MethodError") == true
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "halted", "unix" => now_unix - 5))[1] == false
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "crashed", "unix" => now_unix - 5))[1] == false

    # a heartbeat whose time is not a number, or is missing -
    healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => "bad",
        "last_saved_unix" => now_unix - 60));
    @test healthy == false
    @test has_line(lines, "`unix`") == true
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting",
        "last_saved_unix" => now_unix - 60))[1] == false
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "waiting", "unix" => true,
        "last_saved_unix" => now_unix - 60))[1] == false

    # a state that is not a state of the recorder, and no state -
    healthy, lines = check_heartbeat(dir, now_unix, Dict{String,Any}("state" => "resting", "unix" => now_unix - 5,
        "last_saved_unix" => now_unix - 60));
    @test healthy == false
    @test has_line(lines, "resting") == true
    @test check_heartbeat(dir, now_unix, Dict{String,Any}("unix" => now_unix - 5,
        "last_saved_unix" => now_unix - 60))[1] == false

    # a heartbeat file that is not TOML -
    write(joinpath(dir, "state", "heartbeat.toml"), "state = [\n");
    healthy, lines = check_recorder(dir; now_unix = now_unix);
    @test healthy == false
    @test has_line(lines, "could not be read") == true

    # the batches that the recorder gave up on are mentioned -
    good_beat = Dict{String,Any}("state" => "waiting", "unix" => now_unix - 5, "last_saved_unix" => now_unix - 60);
    healthy, lines = check_heartbeat(dir, now_unix, merge(good_beat,
        Dict{String,Any}("counters" => Dict{String,Any}("batches_given_up" => 2, "batches_saved" => 7))));
    @test healthy == true
    @test has_line(lines, "2 batch(es) are missing") == true
    @test has_line(lines, "batches_saved    7") == true
    @test has_line(check_heartbeat(dir, now_unix, good_beat)[2], "are missing") == false

    # counters that are not a table do not break the check -
    @test check_heartbeat(dir, now_unix, merge(good_beat, Dict{String,Any}("counters" => 5)))[1] == true

    # the last five warnings and errors of the log are shown, oldest first, and no other line -
    log_path = joinpath(dir, "logs", "recorder.log");
    @test GdeltSDK._recent_problems(dir) == String[]
    GdeltSDK._append_line(log_path, "2026-12-07T10:00:00Z INFO Recorder started.");
    for number ∈ 1:6
        GdeltSDK._append_line(log_path, "2026-12-07T10:0$(number):00Z WARN Warning $(number)");
    end
    GdeltSDK._append_line(log_path, "2026-12-07T10:07:00Z ERROR Halted: " * repeat("x", 400));
    recent = GdeltSDK._recent_problems(dir);
    @test length(recent) == 5
    @test recent[1] == "  2026-12-07T10:03:00Z WARN Warning 3"
    @test startswith(recent[5], "  2026-12-07T10:07:00Z ERROR Halted: xxx") == true
    @test length(recent[5]) == 302
    healthy, lines = check_heartbeat(dir, now_unix, good_beat);
    @test healthy == true
    @test has_line(lines, "Warning 6") == true
    @test has_line(lines, "Warning 2") == false
    @test has_line(lines, "Recorder started.") == false

    # a log of 1 MB: the check reads the last 64 KB, so a warning of the first line is not shown -
    dir = mktempdir();
    log_path = joinpath(dir, "logs", "recorder.log");
    filler = "2026-12-07T10:00:00Z INFO " * repeat("a", 73);
    GdeltSDK._append_line(log_path, "2026-12-07T09:00:00Z WARN An old warning\n" * repeat(filler * "\n", 10_000) *
        "2026-12-07T11:00:00Z WARN A new warning");
    @test filesize(log_path) > 1_000_000
    @test GdeltSDK._recent_problems(dir) == ["  2026-12-07T11:00:00Z WARN A new warning"]
    @test (@allocated GdeltSDK._recent_problems(dir)) < 1_000_000

    # a line that the 64 KB begin in the middle of is not shown -
    dir = mktempdir();
    log_path = joinpath(dir, "logs", "recorder.log");
    GdeltSDK._append_line(log_path, repeat("x", 50_000) * " WARN the end of a long line " * repeat("y", 40_000) *
        "\n2026-12-07T11:00:00Z WARN A whole line");
    @test GdeltSDK._recent_problems(dir) == ["  2026-12-07T11:00:00Z WARN A whole line"]

    # the heartbeat of a real run -
    dir = mktempdir();
    run_fake(dir, FakeGdelt(S[5:5], S[5]));
    healthy, lines = check_recorder(dir);
    @test healthy == true
    @test has_line(lines, "state            stopped") == true
    @test has_line(lines, "newest finished  $(batch_file(S[5]))") == true
end

# each script is loaded into a module of its own. A script runs its main
# function only when Julia was started with the script -
module RecordScript
    include(joinpath(@__DIR__, "..", "scripts", "record.jl"));
end
module WatchdogScript
    include(joinpath(@__DIR__, "..", "scripts", "watchdog.jl"));
end

@testset "scripts: record.jl" begin

    root = mktempdir();
    mkpath(joinpath(root, "config"));
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT);
    write(joinpath(root, "config", "settings.toml"), "data_dir = \"out\"\nwarn_free_gb = 0\nstop_free_gb = 0\n");
    data = joinpath(root, "out");
    lock_file = joinpath(data, "state", "recorder.pid");

    # a run of zero seconds starts, makes no request, and finishes -
    code, text = printed(() -> RecordScript.main(root, ["0"]));
    @test code == 0
    @test read_beat(data)["state"] == "finished"
    @test isfile(lock_file) == false
    @test occursin("Recorder finished.", text) == true

    # an argument that is not a number of seconds halts, and the message gives the command -
    for argument ∈ ["soon", "-5", "NaN", "Inf"]
        rm(joinpath(data, "state", "heartbeat.toml"); force = true);
        code, text = printed(() -> RecordScript.main(root, [argument]));
        @test code == 0
        @test occursin("julia --project=. --startup-file=no scripts/record.jl 120", text) == true
        @test isfile(joinpath(data, "state", "heartbeat.toml")) == false
    end

    # a lock file that the recorder before this package left behind names a
    # process that is gone, so this run goes ahead -
    write(lock_file, "99999999\n");
    code, text = printed(() -> RecordScript.main(root, ["0"]));
    @test code == 0
    @test read_beat(data)["state"] == "finished"
    @test isfile(lock_file) == false

    # a filter file with nothing to search for halts: exit code 0, so that
    # launchd does not start the recorder again and again -
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n");
    code, text = printed(() -> RecordScript.main(root, ["0"]));
    @test code == 0
    @test read_beat(data)["state"] == "halted"
    @test occursin("Halted:", text) == true
    @test occursin("filters.toml", text) == true
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT);

    # another recorder holds the data folder: a halt, and the heartbeat of that recorder stays. The exit code
    # is 75, which is not 0, so that launchd starts the recorder again when the other recorder is gone -
    lock = GdeltSDK._claim_lock!(data);
    write(joinpath(data, "state", "heartbeat.toml"), "state = \"waiting\"\nunix = 1.0\n");
    code, text = printed(() -> RecordScript.main(root, ["0"]));
    @test code == 75
    @test occursin("process $(getpid())", text) == true
    @test read_beat(data)["state"] == "waiting"
    GdeltSDK._release_lock!(lock);

    # no settings file, and the heartbeat of a finished run in data/ under the
    # root: the halt replaces that heartbeat, so that the watchdog reports the halt -
    root = mktempdir();
    mkpath(joinpath(root, "data", "state"));
    write(joinpath(root, "data", "state", "heartbeat.toml"), "state = \"finished\"\nunix = 1.0\n");
    code, text = printed(() -> RecordScript.main(root, String[]));
    @test code == 0
    @test read_beat(joinpath(root, "data"))["state"] == "halted"
    @test occursin("settings.toml", text) == true

    # an error that is not a halt is a crash: exit code 1, so that launchd starts the recorder again -
    root = mktempdir();
    mkpath(joinpath(root, "config"));
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT);
    write(joinpath(root, "config", "settings.toml"), "data_dir = \"config/filters.toml\"\n");
    code, text = printed(() -> RecordScript.main(root, ["0"]));
    @test code == 1
    @test occursin("Crashed:", text) == true
end

"""
    start_record_script(root::String, base_url::String) -> Base.Process

Start the main function of `scripts/record.jl` in a Julia process of its own,
for the root folder `root`, with a client that reads the pretend GDELT at `base_url`.

The process runs a script file, as `julia scripts/record.jl` does. Julia
treats Control+C differently for code that is given with `-e`.
"""
function start_record_script(root::String, base_url::String)::Base.Process

    script = joinpath(dirname(@__DIR__), "scripts", "record.jl");
    driver = joinpath(mktempdir(), "driver.jl");
    write(driver, "include(ARGS[1]);\n" *
        "exit(main(ARGS[2], String[]; client = GdeltClient(api_base_url = ARGS[3], data_base_url = ARGS[3], " *
        "min_interval_seconds = 0.0, retry_wait_seconds = Float64[])));\n");
    command = `$(Base.julia_cmd()) --startup-file=no --project=$(Base.active_project()) $driver $script $root $base_url`;

    return run(pipeline(ignorestatus(command); stdout = devnull, stderr = devnull); wait = false);
end

"""
    signal_root(dir::String) -> String

A root folder for a recorder in a process of its own: the data folder `dir`, a
cycle every second, and no disk limits, because the disk is the real disk.
"""
function signal_root(dir::String)::String

    root = fake_root(dir);
    write(joinpath(root, "config", "settings.toml"), "data_dir = $(repr(dir))\npoll_seconds = 1\n" *
        "warn_free_gb = 0\nstop_free_gb = 0\n");

    return root;
end

"""
    beat_of(dir::String) -> Dict{String,Any}

The heartbeat of the data folder `dir`, or an empty table when the data folder
has no heartbeat that can be read.
"""
function beat_of(dir::String)::Dict{String,Any}

    path = joinpath(dir, "state", "heartbeat.toml");
    if (isfile(path) == false)
        return Dict{String,Any}();
    end
    beat = TOML.tryparsefile(path);
    if (isa(beat, TOML.ParserError) == true)
        return Dict{String,Any}();
    end

    return beat;
end

"""
    waits_after_cycles(dir::String, cycles::Int) -> Bool

Whether the recorder of the data folder `dir` has run `cycles` cycles or more,
and waits for its next cycle.
"""
function waits_after_cycles(dir::String, cycles::Int)::Bool

    beat = beat_of(dir);
    counters = get(beat, "counters", Dict{String,Any}());

    return (get(beat, "state", "") == "waiting" && get(counters, "cycles", 0) >= cycles);
end

"""
    signal_run(signal::Integer, during_download::Bool) -> NamedTuple

Start `scripts/record.jl` in a process of its own against a pretend GDELT,
send `signal` to the process, and wait for the process to end. The signal is
sent after the third cycle of the recorder: while the recorder waits for its
next cycle, or, with `during_download`, while the recorder downloads the zip
of a batch that GDELT has just listed, which takes 3 seconds.

The first cycles are left alone because Julia compiles the record loop during
them. What Julia does with a signal that arrives in the middle of compiling is
Julia's own business, and not the subject of this test.

### Returns
- `NamedTuple`: with the fields `started` (whether the recorder reached the moment of the signal), `ended` (whether the process ended), `signal` (the signal that ended the process, `0` for a process that exited by itself), `code` (the exit code of the process), `state` (the state of the last heartbeat), `locked` (whether the lock file is still there), and `log` (the log of the recorder).
"""
function signal_run(signal::Integer, during_download::Bool)::NamedTuple

    dir = mktempdir();
    root = signal_root(dir);
    fake = FakeGdelt(S[4:5], S[4]);
    server, base_url = fake_server(fake);
    process = start_record_script(root, base_url);

    started = false;
    ended = false;
    try
        started = wait_until(() -> waits_after_cycles(dir, 3), 120.0);
        if (during_download == true)
            fake.delay[batch_file(S[5])] = 3.0;
            fake.newest = batch_file(S[5]);
            started = wait_until(() -> asked_for(fake, batch_file(S[5])) == 1, 60.0);
            sleep(0.5);
        end
        kill(process, signal);
        ended = wait_until(() -> process_exited(process), 60.0);
    finally
        if (process_running(process) == true)
            kill(process, Base.SIGKILL);
        end
        wait(process);
        close(server);
    end

    return (started = started, ended = ended, signal = process.termsignal, code = process.exitcode,
        state = get(beat_of(dir), "state", ""), locked = isfile(joinpath(dir, "state", "recorder.pid")),
        log = log_of(dir));
end

@testset "scripts: Control+C and kill end record.jl as a stopped run" begin

    if (Sys.iswindows() == false)

        # Julia calls the exit function of the recorder on either signal. The exit function writes the
        # heartbeat of a stopped run, removes the lock file, and ends the process with exit code 0 -
        for (signal, during_download) ∈ [(Base.SIGINT, false), (Base.SIGINT, true),
            (Base.SIGTERM, false), (Base.SIGTERM, true)]
            @testset "signal $(signal), during a download: $(during_download)" begin
                result = signal_run(signal, during_download);
                @test result.started == true
                @test result.ended == true
                @test result.signal == 0
                @test result.code == 0
                @test result.state == "stopped"
                @test result.locked == false
                @test occursin("INFO Stopped: the Julia process is exiting.", result.log) == true
                @test occursin("ERROR", result.log) == false
                @test occursin("WARN", result.log) == false
            end
        end
    end
end

@testset "scripts: watchdog.jl" begin

    # the data folder of config/settings.toml, with the heartbeat of a stopped run -
    dir = mktempdir();
    root = fake_root(dir);
    mkpath(joinpath(dir, "state"));
    write(joinpath(dir, "state", "heartbeat.toml"), "state = \"stopped\"\nunix = 1.0\n");
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 0
    @test occursin("data folder              $(dir)", text) == true
    @test occursin("state            stopped", text) == true
    @test occursin("\nHEALTHY\n", text) == true

    # a halted recorder -
    write(joinpath(dir, "state", "heartbeat.toml"), "state = \"halted\"\nunix = 1.0\nreason = \"Halted: Disk is full.\"\n");
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 1
    @test occursin("Halted: Disk is full.", text) == true
    @test occursin("\nUNHEALTHY\n", text) == true

    # a data folder named as the argument is checked in place of the data folder of the settings -
    other = mktempdir();
    mkpath(joinpath(other, "state"));
    write(joinpath(other, "state", "heartbeat.toml"), "state = \"finished\"\nunix = 1.0\n");
    code, text = printed(() -> WatchdogScript.main(root, [other]));
    @test code == 0
    @test occursin("data folder              $(other)", text) == true

    # no settings file: data/ under the root, which has no heartbeat here -
    root = mktempdir();
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 1
    @test occursin(joinpath(root, "data", "state", "heartbeat.toml"), text) == true

    # a settings file that is not TOML: unhealthy, with the error, and no exception -
    mkpath(joinpath(root, "config"));
    write(joinpath(root, "config", "settings.toml"), "data_dir = [\n");
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 1
    @test occursin(joinpath(root, "config", "settings.toml"), text) == true
    @test occursin("\nUNHEALTHY\n", text) == true

    # a data_dir that is not text -
    write(joinpath(root, "config", "settings.toml"), "data_dir = 5\n");
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 1
    @test occursin("data_dir", text) == true
end

@testset "scripts: launchd.sh" begin

    script = joinpath(dirname(@__DIR__), "scripts", "launchd.sh");
    julia = joinpath(Sys.BINDIR, "julia");

    if (Sys.iswindows() == false)

        # a checkout whose path holds a character that XML reserves -
        checkout = joinpath(mktempdir(), "R&D <1>");
        mkpath(joinpath(checkout, "scripts"));
        copy = joinpath(checkout, "scripts", "launchd.sh");
        cp(script, copy);
        shown = read(setenv(`bash $(copy) show`, merge(ENV, Dict("JULIA" => julia))), String);
        @test occursin("R&amp;D &lt;1&gt;/scripts/record.jl</string>", shown) == true
        @test occursin("R&amp;D &lt;1&gt;/scripts/watchdog.jl</string>", shown) == true
        @test occursin("R&D", shown) == false

        # the two job files are well-formed -
        files = split(shown, "<?xml"; keepempty = false);
        @test length(files) == 2
        if (isnothing(Sys.which("plutil")) == false)
            for file ∈ files
                lint = pipeline(pipeline(IOBuffer("<?xml" * file), `plutil -lint -`); stdout = devnull);
                @test success(lint) == true
            end
        end

        # the status command exits with the answer of the watchdog -
        dir = mktempdir();
        mkpath(joinpath(dir, "state"));
        write(joinpath(dir, "state", "heartbeat.toml"), "state = \"halted\"\nunix = 1.0\n");
        status = run(pipeline(ignorestatus(setenv(`bash $(script) status $(dir)`, merge(ENV, Dict("JULIA" => julia))));
            stdout = devnull, stderr = devnull));
        @test status.exitcode == 1
        write(joinpath(dir, "state", "heartbeat.toml"), "state = \"stopped\"\nunix = 1.0\n");
        status = run(pipeline(ignorestatus(setenv(`bash $(script) status $(dir)`, merge(ENV, Dict("JULIA" => julia))));
            stdout = devnull, stderr = devnull));
        @test status.exitcode == 0

        # a command that the script does not know -
        status = run(pipeline(ignorestatus(`bash $(script) restart`); stdout = devnull, stderr = devnull));
        @test status.exitcode == 2
    end
end


# === THE FIXES OF THE FINAL REVIEW BELOW HERE ================================ #
@testset "recorder: a stop that is asked for before the run starts ends the run" begin

    dir = mktempdir();
    fake = FakeGdelt(S[5:5], S[5]);
    server, base_url = fake_server(fake);
    try
        recorder = fake_recorder(dir, base_url);
        recorder.wait_step_seconds = 0.1;

        # the task of record! has not started when stop! is called -
        done = false;
        redirect_stdout(devnull) do
            task = @async record!(recorder);
            stop!(recorder);
            done = wait_until(() -> istaskdone(task), 5.0);
            if (done == false)
                stop!(recorder);
                wait(task);
            end
        end
        @test done == true
        @test isempty(fake.asked) == true
        @test read_beat(dir)["state"] == "stopped"
        @test isfile(joinpath(dir, "state", "recorder.pid")) == false

        # the stop is used up: the next run of the recorder records -
        @test recorder.stop_requested == false
        redirect_stdout(devnull) do
            record!(recorder; duration_seconds = 0);
        end
        @test read_beat(dir)["state"] == "finished"
    finally
        close(server);
    end
end

@testset "recorder: a key of the filter file that is not a filter" begin

    path = joinpath(mktempdir(), "filters.toml");
    write(path, "keywords = [\"nfl\"]\ntheems = [\"TAX_FNCACT\"]\n");
    message = "";
    try
        GdeltSDK._load_filters(path);
    catch exception
        message = sprint(showerror, exception);
    end
    @test occursin("`theems`", message) == true
    @test occursin("keywords, themes", message) == true
    @test occursin(path, message) == true

    # the halt of a recorder that connects with such a file -
    dir = mktempdir();
    root = fake_root(dir);
    write(joinpath(root, "config", "filters.toml"), "keyword = [\"nfl\"]\nthemes = [\"TAX_FNCACT\"]\n");
    @test occursin("`keyword`", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(dir)["state"] == "halted"
end

@testset "recorder: a status that says nothing about the batch is not counted" begin

    function a_day_later(recorder::GdeltRecorder)::Nothing
        recorder.clock = FakeClock(DateTime(2026, 11, 2, 1, 5));
        return nothing;
    end

    # HTTP 403 and 407 come from a proxy or from the way to GDELT, not from the batch: the recorder asks
    # again in every cycle, and gives up on nothing -
    for status ∈ [401, 403, 407]
        dir = mktempdir();
        GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
        fake = FakeGdelt([S[3], S[4], S[5]], S[5]);
        fake.status[batch_file(S[3])] = status;
        run = run_fake(dir, fake; pauses = 10, prepare = a_day_later);
        @test run.beats[10]["counters"]["batches_given_up"] == 0
        @test run.beats[10]["state"] == "retrying"
        @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
        @test GdeltSDK._load_checkpoint(dir) == batch_file(S[2])
        @test asked_for(fake, batch_file(S[3])) == 10
    end
end

@testset "recorder: a list of the newest files that cannot be right" begin

    function list_server(text::String)::Tuple{HTTP.Server,String}
        function respond(request::HTTP.Request)::HTTP.Response
            return HTTP.Response(200, text);
        end
        return start_server(respond);
    end
    hash = repeat("a", 32);
    address = "http://data.gdeltproject.org/gdeltv2/";

    # a size that is not above zero, and a hash that is not 32 hexadecimal digits: the line is not used -
    for line ∈ ["0 $(hash) $(address)$(batch_file(S[5]))", "-5 $(hash) $(address)$(batch_file(S[5]))",
        "100 $(repeat("z", 32)) $(address)$(batch_file(S[5]))", "100 abc $(address)$(batch_file(S[5]))"]
        server, base_url = list_server(line * "\n");
        try
            recorder = fake_recorder(mktempdir(), base_url);
            @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._latest_gkg(recorder)
        finally
            close(server);
        end
    end

    # a batch whose time is more than two hours after the clock of the recorder: the list is refused,
    # and the checkpoint stays. The clock of the recorder stands at 2026-11-01 01:05 -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt([S[5], "20271101000000"], "20271101000000");
    run = run_fake(dir, fake; pauses = 2);
    @test run.waits == [30.0, 60.0]
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])
    @test isfile(joinpath(dir, "state", "missing_batches.txt")) == false
    @test run.beats[2]["counters"]["batches_given_up"] == 0
    @test occursin("20271101000000.gkg.csv.zip", log_of(dir)) == true
    @test occursin("after the clock of this computer", log_of(dir)) == true

    # a batch less than two hours after the clock is taken: the time in the name of a batch can be after the clock -
    dir = mktempdir();
    fake = FakeGdelt(["20261101030000"], "20261101030000");
    run = run_fake(dir, fake);
    @test run.waits == [10.0]
    @test isfile(meta_file(dir, "20261101030000")) == true
end

@testset "recorder: a zip whose GKG file holds no rows is not kept as a backup" begin

    dir = mktempdir();
    name = batch_file(S[3]);
    empty_zip = zip_of("");
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(empty_zip, name, test_filters(), dir)
    @test isfile(GdeltSDK._backup_path(dir, name)) == false

    # a backup of such a zip, from a recorder before this fix, is removed -
    GdeltSDK._write_atomic(GdeltSDK._backup_path(dir, name), empty_zip);
    @test_throws GdeltSDK._GdeltBatchProblem GdeltSDK._store_batch!(empty_zip, name, test_filters(), dir)
    @test isfile(GdeltSDK._backup_path(dir, name)) == false

    # GDELT first has a zip with no rows for an older batch, and then the good zip: the recorder asks
    # again in the next cycle, and saves the batch -
    function a_day_later(recorder::GdeltRecorder)::Nothing
        recorder.clock = FakeClock(DateTime(2026, 11, 2, 1, 5));
        return nothing;
    end
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[2]));
    fake = FakeGdelt([S[3], S[4]], S[4]);
    fake.zips[batch_file(S[3])] = empty_zip;
    function good_after_one(number::Int)::Nothing
        if (number == 1)
            fake.zips[batch_file(S[3])] = good_zip();
        end
        return nothing;
    end
    run = run_fake(dir, fake; pauses = 2, on_pause = good_after_one, prepare = a_day_later);
    @test run.waits == [30.0, 10.0]
    @test asked_for(fake, batch_file(S[3])) == 2
    @test isfile(meta_file(dir, S[3])) == true
    @test run.beats[2]["counters"]["batches_given_up"] == 0
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])
end

@testset "recorder: a batch is complete only when its gzip can be read and its description is its own" begin

    dir = mktempdir();
    filters = test_filters();
    name = batch_file(S[1]);
    other = batch_file(S[2]);
    @test GdeltSDK._store_batch!(good_zip(), name, filters, dir).status == :saved
    @test GdeltSDK._store_batch!(good_zip(), other, filters, dir).status == :saved
    @test GdeltSDK._is_complete(dir, filters, name) == true
    matches = GdeltSDK._matches_path(dir, filters, name);
    meta = GdeltSDK._meta_path(dir, filters, name);
    good_matches = read(matches);
    good_meta = read(meta, String);

    # a gzip of zero bytes, as a power cut can leave it, and a gzip that is cut short -
    write(matches, UInt8[]);
    @test GdeltSDK._is_complete(dir, filters, name) == false

    # the backup of such a batch is not pruned -
    @test isempty(GdeltSDK._prune_backups!(dir, filters; now_utc = DateTime(2027, 1, 1))) == false
    @test isfile(GdeltSDK._backup_path(dir, name)) == true
    @test isfile(GdeltSDK._backup_path(dir, other)) == false

    write(matches, good_matches[1:end-8]);
    @test GdeltSDK._is_complete(dir, filters, name) == false
    write(matches, good_matches);
    @test GdeltSDK._is_complete(dir, filters, name) == true

    # a description of another batch, and a description whose count of rows differs from the gzip -
    write(meta, read(GdeltSDK._meta_path(dir, filters, other), String));
    @test GdeltSDK._is_complete(dir, filters, name) == false
    info = TOML.parse(good_meta);
    info["matched_rows"] = info["matched_rows"] + 1;
    write(meta, GdeltSDK._toml_text(info));
    @test GdeltSDK._is_complete(dir, filters, name) == false
    write(meta, good_meta);
    @test GdeltSDK._is_complete(dir, filters, name) == true

    # the recorder saves a batch again when its gzip is empty -
    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    run_fake(dir, fake);
    matches = GdeltSDK._matches_path(dir, test_filters(), batch_file(S[5]));
    @test isfile(matches) == true
    write(matches, UInt8[]);
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    run = run_fake(dir, fake);
    @test run.beats[1]["counters"]["batches_saved"] == 1
    @test run.beats[1]["counters"]["batches_repeat"] == 0
    @test filesize(matches) > 0
    @test isempty(fake.asked) == false
end

@testset "recorder: a halt for a bad setting goes to the data folder of the settings file" begin

    # the data folder is on another disk, and holds the heartbeat of a run that was stopped to edit the settings -
    dir = mktempdir();
    root = fake_root(dir);
    mkpath(joinpath(dir, "state"));
    write(joinpath(dir, "state", "heartbeat.toml"), "state = \"stopped\"\nunix = 1.0\n");
    write(joinpath(root, "config", "settings.toml"), "data_dir = $(repr(dir))\npoll_seconds = 0\n");

    @test occursin("poll_seconds", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(dir)["state"] == "halted"
    @test isdir(joinpath(root, "data")) == false

    # the watchdog reads the same folder, and reports the halt -
    code, text = printed(() -> WatchdogScript.main(root, String[]));
    @test code == 1
    @test occursin("poll_seconds", text) == true

    # a key that is not a setting, with a data folder that is named relative to the root -
    root = mktempdir();
    mkpath(joinpath(root, "config"));
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT);
    write(joinpath(root, "config", "settings.toml"), "data_dir = \"out\"\npol_seconds = 30\n");
    @test occursin("pol_seconds", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(joinpath(root, "out"))["state"] == "halted"

    # a data_dir that is not text: data/ under the root, as before -
    write(joinpath(root, "config", "settings.toml"), "data_dir = 5\n");
    @test occursin("data_dir", halt_reason(() -> connect_recorder(root))) == true
    @test read_beat(joinpath(root, "data"))["state"] == "halted"
end

@testset "recorder: a halt that the next start can get past" begin

    # most halts need a person: the same start halts again -
    @test GdeltRecorderHalt("The disk is full.").retry == false

    # a data folder that another recorder holds is free again when that recorder ends -
    dir = mktempdir();
    lock = GdeltSDK._claim_lock!(dir);
    retry = false;
    try
        GdeltSDK._claim_lock!(dir);
    catch exception
        retry = exception.retry;
    end
    @test retry == true
    GdeltSDK._release_lock!(lock);
end

@testset "recorder: a download that comes back after the exit function is not saved" begin

    dir = mktempdir();
    GdeltSDK._save_checkpoint!(dir, batch_file(S[4]));
    fake = FakeGdelt(S[5:5], S[5]);
    server, base_url = fake_server(fake);
    recorder = fake_recorder(dir, base_url);

    # the exit function runs while the request for the zip is open, and the zip then arrives whole -
    function exit_during_request(name::String)::Nothing
        if (name == batch_file(S[5]))
            GdeltSDK._stop_at_exit!(recorder);
        end
        return nothing;
    end
    fake.hook = exit_during_request;

    try
        redirect_stdout(devnull) do
            task = @async record!(recorder);
            wait_until(() -> recorder.exiting, 30.0);
            sleep(1.0);
            @test istaskdone(task) == false
        end
    finally
        close(server);
    end
    @test recorder.exiting == true
    @test isfile(meta_file(dir, S[5])) == false
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])
    @test read_beat(dir)["state"] == "stopped"

    # what the end of a real process does: the timer and the lock go -
    close(recorder.beat_timer);
    GdeltSDK._release_lock!(recorder.lock);
end

@testset "recorder: the exit function marks the exit before it writes" begin

    # a heartbeat that the record loop publishes while the exit function works must not replace the heartbeat of
    # the stopped run. The free-space function runs inside the exit function, when the fields of its heartbeat
    # are collected: by then the recorder already says that the process is exiting -
    dir = mktempdir();
    recorder = fake_recorder(dir, "http://127.0.0.1:1");
    recorder.lock = GdeltSDK._claim_lock!(dir);
    recorder.running = true;
    seen = Bool[];
    function note_exiting(path::AbstractString)::Float64
        push!(seen, recorder.exiting);
        return 100e9;
    end
    recorder.free_space = note_exiting;
    GdeltSDK._stop_at_exit!(recorder);
    @test isempty(seen) == false
    @test all(seen) == true
    GdeltSDK._release_lock!(recorder.lock);
end

@testset "a live recorder keeps ownership during stale PID recovery" begin
    dir = mktempdir();
    path = GdeltSDK._lock_path(dir);
    holder = GdeltSDK._claim_lock!(dir);
    try
        if Sys.isunix()
            # A suspended process cannot refresh its PID file. Age it beyond the former timeout.
            run(`touch -t 200001010000 $path`);
            @test_throws GdeltRecorderHalt GdeltSDK._claim_lock!(dir)
        end
        # A stale marker cannot grant a second writer ownership while a claim is active.
        original = path * ".original";
        mv(path, original);
        try
            write(path, "99999999\n");
            @test_throws GdeltRecorderHalt GdeltSDK._claim_lock!(dir)
            @test_throws GdeltRecorderHalt GdeltSDK._halt_before_start!(dir, "bad settings")
            @test !isfile(GdeltSDK._heartbeat_path(dir))
        finally
            mv(original, path; force = true);
        end
    finally
        GdeltSDK._release_lock!(holder);
    end
    successor = GdeltSDK._claim_lock!(dir);
    try
        @test startswith(read(path, String), string(getpid()))
    finally
        GdeltSDK._release_lock!(successor);
    end
end

@testset "simultaneous recorder starts recover one abandoned PID" begin
    dir = mktempdir();
    path = GdeltSDK._lock_path(dir);
    mkpath(dirname(path));
    write(path, "99999999\n");
    script = """
        using GdeltSDK
        println("ready"); flush(stdout); readline()
        owner = try
            GdeltSDK._claim_lock!(ARGS[1])
        catch err
            err isa GdeltRecorderHalt && err.retry || rethrow()
            nothing
        end
        println(isnothing(owner) ? "busy" : "owner"); flush(stdout); readline()
        isnothing(owner) || GdeltSDK._release_lock!(owner)
        """;
    cmd = `$(Base.julia_cmd()) --project=$(dirname(@__DIR__)) --startup-file=no -e $script $dir`;
    workers = Base.Process[];
    try
        for _ in 1:2
            push!(workers, open(ignorestatus(cmd), "r+"));
        end
        @test [readline(worker) for worker in workers] == ["ready", "ready"]
        for worker in workers
            println(worker, "start"); flush(worker);
        end
        results = [readline(worker) for worker in workers];
        @test sort(results) == ["busy", "owner"]
        if count(==("owner"), results) == 1
            owner = workers[findfirst(==("owner"), results)];
            @test startswith(read(path, String), string(getpid(owner)))
            @test_throws GdeltRecorderHalt GdeltSDK._claim_lock!(dir)
            kill(owner, Base.SIGKILL);
            wait(owner);
            next_owner = GdeltSDK._claim_lock!(dir);
            try
                @test startswith(read(path, String), string(getpid()))
            finally
                GdeltSDK._release_lock!(next_owner);
            end
        end
    finally
        for worker in workers
            if process_running(worker)
                close(worker.in);
            end
            wait(worker);
            close(worker);
        end
    end
end

@testset "recorder retries listed off-grid batches in timestamp order" begin
    first = "20261101003700";
    second = "20261101004212";
    next_slot = S[4];
    for restart in (false, true)
        dir = mktempdir();
        fake = FakeGdelt([first, second, next_slot], first);
        fake.status[batch_file(first)] = 404;
        function advance_listing(cycle::Int)
            if cycle == 1
                fake.newest = batch_file(second);
            elseif cycle == 2
                fake.newest = batch_file(next_slot);
                delete!(fake.status, batch_file(first));
            end
        end
        if restart
            run_fake(dir, fake; pauses = 2, on_pause = advance_listing);
            run_fake(dir, fake);
        else
            run = run_fake(dir, fake; pauses = 3, on_pause = advance_listing);
            @test run.beats[2]["behind_batches"] == 2
        end
        requests = filter(!=("lastupdate.txt"), fake.asked);
        @test requests == batch_file.([first, first, first, second, next_slot])
        for stamp in (first, second, next_slot)
            @test isfile(meta_file(dir, stamp)) && TOML.parsefile(meta_file(dir, stamp))["md5_verified"]
        end
        @test GdeltSDK._load_checkpoint(dir) == batch_file(next_slot)
        @test !isfile(joinpath(dir, "state", "missing_batches.txt"))
        empty!(fake.asked);
        run_fake(dir, fake);
        @test fake.asked == ["lastupdate.txt"]
    end
end

@testset "recorder counts off-grid batches against the catch-up limit" begin
    first = "20261101003700";
    second = "20261101004212";
    dir = mktempdir();
    fake = FakeGdelt([first, second, S[4], S[5]], first);
    fake.status[batch_file(first)] = 404;
    run_fake(dir, fake);
    fake.newest = batch_file(second);
    run_fake(dir, fake);
    fake.newest = batch_file(S[5]);
    empty!(fake.asked);
    run = run_fake(dir, fake; catchup = 2);
    @test fake.asked == ["lastupdate.txt", batch_file(S[4]), batch_file(S[5])]
    @test run.beats[1]["counters"]["batches_given_up"] == 2
    path = joinpath(dir, "state", "missing_batches.txt");
    @test isfile(path) && occursin("2 batches from $(batch_file(first)) to $(batch_file(second))", read(path, String))
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[5])
end

@testset "recorder recovers off-grid entries across checkpoint writes" begin
    dir = mktempdir();
    off_grid = "20261101003700";
    name = batch_file(off_grid);
    fake = FakeGdelt([off_grid, S[4]], off_grid);
    fake.status[name] = 404;
    run_fake(dir, fake);

    # Recover a listing saved just before the initial checkpoint reached disk.
    pending = joinpath(dir, "state", "off_grid.tsv");
    entries = read(pending, String);
    rm(GdeltSDK._checkpoint_path(dir));
    fake.newest = batch_file(S[4]);
    delete!(fake.status, name);
    original = fake.zips[name];
    fake.zips[name] = copy(original);
    fake.zips[name][10] ⊻= 0xff;
    retry = run_fake(dir, fake);
    @test retry.beats[1]["behind_batches"] == 2
    @test occursin("MD5 hash", log_of(dir))
    @test GdeltSDK._load_checkpoint(dir) == batch_file(S[3])
    @test !isfile(meta_file(dir, off_grid))
    fake.zips[name] = original;
    run_fake(dir, fake);
    @test TOML.parsefile(meta_file(dir, off_grid))["md5_verified"]
    @test !isfile(pending)

    # Recover a completed checkpoint whose pending file had not yet been cleaned.
    write(pending, entries);
    empty!(fake.asked);
    run_fake(dir, fake);
    @test fake.asked == ["lastupdate.txt"]
    @test !isfile(pending)

    for damaged in ("", "$name\tbad-size\tbad-hash\n")
        write(pending, damaged);
        empty!(fake.asked);
        @test_throws GdeltRecorderHalt run_fake(dir, fake)
        @test isempty(fake.asked)
        @test GdeltSDK._load_checkpoint(dir) == batch_file(S[4])
    end
end
