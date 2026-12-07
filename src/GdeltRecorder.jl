# GDELT recorder: collects batches of news records and keeps only the rows that
# match our filters.
#
# For each batch (GDELT publishes one about every 15 minutes), `handle_batch!`:
#   1. Downloads the English GKG zip. The newest batch is also checked against
#      the size and MD5 hash in GDELT's latest-file list.
#   2. Keeps a backup of the zip, and keeps only the rows that match the filters.
#   3. Saves those rows (compressed) plus a small file describing the batch.
#   4. Remembers that the batch is done (state/last_batch.txt).
# Old backup zips that are processed are deleted after seven days.
#
# Two ways to run it:
#   run_once    one batch (the newest), then stop. This is the first version.
#   run_recorder  the long-running version used by bin/run.jl: it checks GDELT
#               every minute, fetches every batch it has missed since the last
#               one it saved (catch-up), writes a heartbeat file, keeps only one
#               copy running, and ends with an exit code that says whether a
#               restart would help (see `main` at the bottom). The macOS setup
#               that restarts it is bin/launchd.sh; bin/watchdog.jl checks the
#               heartbeat.
#
# GKG means Global Knowledge Graph. Each row of a GKG file describes one news
# article. Columns are separated by tabs. The full article text is not included.
module GdeltRecorder

# These come with Julia: dates and times, web downloads, SHA-256 hashing
# and reading or writing TOML files.
using Dates, Downloads, SHA, TOML
# These are installed packages: gzip compression, MD5 hashing and zip files.
using CodecZlib, MD5, ZipArchives

# Where to find GDELT's files, what an English GKG file name looks like
# (14 digits for the batch stamp) and how many columns each row should have.
const LATEST_URL = "http://data.gdeltproject.org/gdeltv2/lastupdate.txt"
const FILE_PREFIX = "http://data.gdeltproject.org/gdeltv2/"
const GKG_NAME = r"^\d{14}\.gkg\.csv\.zip$"
const COLUMN_COUNT = 27

# Timing of the long-running recorder. GDELT publishes a batch every 15 minutes.
const SLOT_MILLISECONDS = 15 * 60 * 1000
const HEARTBEAT_EVERY = 15      # seconds between heartbeat rewrites
const LONGEST_WAIT = 300        # longest pause (seconds) after failed cycles
const MAX_BATCH_TRIES = 8       # cycles before one failing batch is given up
const MAX_404_TRIES = 2         # same, for an older batch GDELT does not have

# An error that starting again cannot fix: a nearly full disk, a missing or
# empty filter file, a damaged state file, a changed file format, or another
# copy already running. `main` stops for good on these (exit code 0) instead
# of crashing, so the restart service does not keep retrying.
struct HaltRecorder <: Exception
    reason::String
end
Base.showerror(io::IO, halt::HaltRecorder) = print(io, halt.reason)

# Every row of a batch had the wrong number of columns. GDELT probably changed
# the file layout, so the code has to be updated by a person.
struct FormatChanged <: Exception
    message::String
end
Base.showerror(io::IO, e::FormatChanged) = print(io, e.message)

# The internet or GDELT's server could not be reached (nothing came back).
struct NetworkDown <: Exception
    url::String
    detail::String
end
Base.showerror(io::IO, e::NetworkDown) = print(io, "Could not reach $(e.url): $(e.detail)")

# GDELT answered, but with an error status such as 404 (not found).
struct HttpStatus <: Exception
    url::String
    status::Int
end
Base.showerror(io::IO, e::HttpStatus) = print(io, "HTTP status $(e.status) from $(e.url)")

# One batch could not be used (wrong size or hash, not a zip, damaged zip, no
# rows). Trying again later may help; after several tries the batch is given up.
struct BatchProblem <: Exception
    name::String
    detail::String
end
Base.showerror(io::IO, e::BatchProblem) = print(io, "Problem with $(e.name): $(e.detail)")

# Which columns we search, counting from 1. Tone is in column 16; it is not
# searched, but it is saved with the rest of each matching row.
const URL_COLUMN = 5
const THEME_COLUMNS = (8, 9)
const NAME_COLUMNS = (13, 15, 24)  # persons, organizations, all names
const EXTRAS_COLUMN = 27

# The filter settings after loading:
#   keywords: words or phrases, already cleaned up by as_words
#   themes:   GDELT theme codes that must match exactly
#   version:  short ID made from the filter file's contents
struct Filters
    keywords::Vector{String}
    themes::Set{String}
    version::String
end

# Some rows may contain bytes that are not valid text (UTF-8). Replace those
# characters with spaces so that searching does not fail. This only affects the
# copy used for searching, not what gets saved.
clean_text(text) = isvalid(text) ? String(text) : map(c -> isvalid(c) ? c : ' ', String(text))

# Turn text into lowercase words with one space between them and one space at
# each end. Punctuation becomes a space. Example:
#   "NFL-Week 12!"  becomes  " nfl week 12 "
# The outer spaces make sure only whole words match, so " nfl " is not found
# inside "inflation".
function as_words(text)
    words = replace(lowercase(clean_text(text)), r"[^\p{L}\p{N}]+" => " ")
    return string(" ", strip(words), " ")
end

# Read the filter file. Empty keywords are dropped, because they could match
# almost anything. Stops with an error if nothing is left to search for.
# The version ID comes from the whole file, so ANY edit (even to a comment)
# creates a new version with its own output folder.
function load_filters(path)
    content = read(path, String)
    config = TOML.parse(content)
    keywords = [as_words(k) for k in get(config, "keywords", String[])]
    filter!(k -> !isempty(strip(k)), keywords)
    themes = Set{String}(get(config, "themes", String[]))
    if isempty(keywords) && isempty(themes)
        error("$path has no keywords or themes")
    end
    version = bytes2hex(sha256(content))[1:12]
    return Filters(keywords, themes, version)
end

# True if any keyword appears in this piece of text as a whole word or phrase.
function has_keyword(text, filters)
    words = as_words(text)
    return any(k -> occursin(k, words), filters.keywords)
end

# Decide whether to keep one row. "fields" is the row split into columns.
# The row is kept as soon as any one check succeeds.
function row_matches(fields, filters)
    # Check 1: theme codes. Entries are separated by ";". In each entry, the
    # theme code is the part before the first ",". It must match exactly,
    # including upper and lower case.
    for column in THEME_COLUMNS
        for block in eachsplit(fields[column], ';')
            theme = first(eachsplit(block, ','))
            if theme in filters.themes
                return true
            end
        end
    end
    # Check 2: keywords in persons, organizations and all names.
    for column in NAME_COLUMNS
        # Check one name at a time so a phrase cannot span two names
        if any(block -> has_keyword(block, filters), eachsplit(fields[column], ';'))
            return true
        end
    end
    # Check 3: keywords in the article's web address.
    if has_keyword(fields[URL_COLUMN], filters)
        return true
    end
    # Check 4: keywords in the page title, if the extras column has one.
    title = match(r"<PAGE_TITLE>(.*?)</PAGE_TITLE>", clean_text(fields[EXTRAS_COLUMN]))
    return title !== nothing && has_keyword(title.captures[1], filters)
end

# Go through every line of the unzipped file and collect the matching ones.
# Matching lines are kept exactly as GDELT wrote them. Empty lines are ignored.
# A line with the wrong number of columns is counted as malformed and is
# not saved.
function filter_rows(data::Vector{UInt8}, filters)
    text = String(copy(data))
    matched = SubString{String}[]
    total = 0
    malformed = 0
    for line in eachsplit(text, '\n')
        if isempty(line)
            continue
        end
        total += 1
        fields = split(line, '\t')
        if length(fields) != COLUMN_COUNT
            malformed += 1
        elseif row_matches(fields, filters)
            push!(matched, line)
        end
    end
    return (matched = matched, total = total, malformed = malformed)
end

# Each line of the latest-file list holds a file size, an MD5 hash and a web
# address. Return those details for the English GKG file. Other file types are
# ignored, as are addresses that do not start with the expected GDELT prefix.
function parse_lastupdate(text)
    for line in eachsplit(text, '\n')
        parts = split(line)
        if length(parts) != 3 || !startswith(parts[3], FILE_PREFIX)
            continue
        end
        name = String(parts[3][length(FILE_PREFIX)+1:end])
        if occursin(GKG_NAME, name)
            return (size = parse(Int, parts[1]), md5 = String(parts[2]),
                    url = String(parts[3]), name = name)
        end
    end
    error("No English GKG file in the latest-file list")
end

# Make sure the downloaded file matches the size and hash in GDELT's list.
# A mismatch stops the run before the file is saved. This catches incomplete or
# damaged downloads. The list and file both arrive over plain HTTP, so this
# does not prove who sent them.
function verify_download(bytes, expected_size, expected_md5)
    if length(bytes) != expected_size
        error("Size mismatch: got $(length(bytes)), expected $expected_size")
    end
    if bytes2hex(md5(bytes)) != lowercase(expected_md5)
        error("Hash mismatch")
    end
    return true
end

# Small helpers:
#   batch_time: reads the 14-digit stamp at the start of a file name. It is the
#               batch's label. It is not an article's publication time, and it
#               should not be treated as the time the file became available.
#   utc_text:   writes a time like 2026-11-28T21:45:00Z
#   meta_path:  location of a batch's description file for one filter version
batch_time(name) = DateTime(name[1:14], dateformat"yyyymmddHHMMSS")
utc_text(time) = string(Dates.format(time, dateformat"yyyy-mm-ddTHH:MM:SS"), "Z")
meta_path(data_dir, filters, name) =
    joinpath(data_dir, "matches", filters.version, name[1:14] * ".meta.toml")

# Save a file safely: write it under a temporary name, then rename it. This
# helps avoid a half-written file under the real name if the program stops.
function write_atomic(path, bytes)
    mkpath(dirname(path))
    temporary = path * ".part"
    write(temporary, bytes)
    mv(temporary, path; force = true)
end

# Handle one downloaded zip: back it up, filter it and save the results.
# Returns a status (:saved or :skipped) and the row counts.
# `md5_verified` says whether the zip was checked against GDELT's list. Only
# the newest batch can be: the list does not include older ones.
function process_zip(zipbytes, name, filters, data_dir; downloaded_at = now(UTC),
                     md5_verified = true)
    if !occursin(GKG_NAME, name)
        error("Unexpected file name: $name")
    end
    # Keep a copy of the zip. An existing backup is never overwritten.
    backup = joinpath(data_dir, "raw_zips", name)
    if !isfile(backup)
        write_atomic(backup, zipbytes)
    end

    # If this batch already has a description file for these filters, it is
    # done. Skip it so nothing is duplicated. The counts are returned as 0.
    meta = meta_path(data_dir, filters, name)
    if isfile(meta)
        return (status = :skipped, total = 0, matched = 0, malformed = 0)
    end

    # Unzip in memory. The zip must contain exactly one file.
    archive = ZipReader(zipbytes)
    data = zip_readentry(archive, only(zip_names(archive)))
    rows = filter_rows(data, filters)
    # An empty file, or one where every row has the wrong number of columns, is
    # an error. Otherwise a format change could look like "no matches".
    if rows.total == 0
        error("No rows in $name.")
    end
    if rows.malformed == rows.total
        throw(FormatChanged("No readable rows in $name: every row has the wrong number " *
                            "of columns. The file format may have changed."))
    end

    # Join the matching rows and save them as a gzip file. If nothing matched,
    # an empty gzip file is still saved.
    output = IOBuffer()
    for line in rows.matched
        write(output, line, '\n')
    end
    saved = joinpath(dirname(meta), name[1:14] * ".gkg.tsv.gz")
    write_atomic(saved, transcode(GzipCompressor, take!(output)))

    # Describe the batch: source file, times (UTC), filter version and counts.
    info = Dict(
        "source_file" => name,
        "batch_time_utc" => utc_text(batch_time(name)),
        "downloaded_at_utc" => utc_text(downloaded_at),
        "filter_version" => filters.version,
        "total_rows" => rows.total,
        "matched_rows" => length(rows.matched),
        "malformed_rows" => rows.malformed,
        "md5_verified" => md5_verified,
    )
    # Written last: this file marks the batch as complete.
    write_atomic(meta, sprint(io -> TOML.print(io, info; sorted = true)))
    return (status = :saved, total = rows.total, matched = length(rows.matched),
            malformed = rows.malformed)
end

# Delete a backup zip only if BOTH are true:
#   - its batch stamp is more than 7 days old, and
#   - it was processed with the current filter version.
# Saved matches are never deleted. Returns the names of the removed zips.
function prune_backup(data_dir, filters; now_utc = now(UTC), days = 7)
    folder = joinpath(data_dir, "raw_zips")
    removed = String[]
    if !isdir(folder)
        return removed
    end
    for name in readdir(folder)
        if occursin(GKG_NAME, name) && batch_time(name) < now_utc - Day(days) &&
           isfile(meta_path(data_dir, filters, name))
            rm(joinpath(folder, name))
            push!(removed, name)
        end
    end
    return removed
end

# Is this a web problem worth trying again? Yes when nothing came back, or when
# GDELT's server reports its own error (status 500 and above). No for anything
# else, such as "not found" (404) or a wrong hash.
retryable(e) = e isa NetworkDown || e isa Downloads.RequestError ||
               (e isa HttpStatus && e.status >= 500)

# Run a web request, and if it fails, wait and try again: up to 6 tries,
# 30 seconds apart. Only web problems (see `retryable`) are retried. Any other
# error, or a failure on the last try, stops the run. The extra settings (pause
# and can_retry) let the tests run without really waiting.
function with_retries(action; attempts = 6, wait_seconds = 30, pause = sleep,
                      can_retry = retryable)
    for attempt in 1:attempts
        try
            return action()
        catch e
            if attempt == attempts || !can_retry(e)
                rethrow()
            end
            @warn "Request failed. Retrying." attempt wait_seconds error = sprint(showerror, e)
            pause(wait_seconds)
        end
    end
end

# Turn an error from the download library into one of our own types, so the
# rest of the code does not depend on the library's details: no response at all
# is NetworkDown, and a response with an error status is HttpStatus.
function classify_download_error(e, url)
    e isa Downloads.RequestError || return e
    response = hasproperty(e, :response) ? e.response : nothing
    status = (response !== nothing && hasproperty(response, :status)) ? response.status : nothing
    status isa Integer && return HttpStatus(url, Int(status))
    return NetworkDown(url, first(sprint(showerror, e), 300))
end

# Download a web address into memory, with retries. Each try has a
# 120-second time limit.
function fetch_bytes(url; attempts = 6, wait_seconds = 30, pause = sleep)
    return with_retries(; attempts, wait_seconds, pause) do
        try
            take!(Downloads.download(url, IOBuffer(); timeout = 120))
        catch e
            throw(classify_download_error(e, url))
        end
    end
end

# The whole job for one run. Returns the file name, status and row counts.
function run_once(config_path, data_dir)
    filters = load_filters(config_path)
    # Keep a copy of the filters used for this version
    copy_path = joinpath(data_dir, "matches", filters.version, "filters.toml")
    if !isfile(copy_path)
        write_atomic(copy_path, read(config_path))
    end
    # Find the newest batch, then download it.
    latest = parse_lastupdate(String(fetch_bytes(LATEST_URL)))
    zipbytes = fetch_bytes(latest.url)
    # Download time comes from this computer's clock.
    downloaded_at = now(UTC)
    # Check first. Nothing from a bad download gets saved.
    verify_download(zipbytes, latest.size, latest.md5)
    result = process_zip(zipbytes, latest.name, filters, data_dir; downloaded_at)
    # Clean up old backups. This is not reached if an earlier step fails.
    prune_backup(data_dir, filters)
    return (file = latest.name, result...)
end

# ================================================================ Running continuously

# ---------------------------------------------------------------- Files and settings

# Add one line to the end of a text file.
function append_line(path, line)
    mkpath(dirname(path))
    open(path, "a") do io
        println(io, line)
        flush(io)
    end
end

# Print a message and add it to the log file. If the log file cannot be written
# (for example, the disk is full), the message still appears on screen.
function log_line(data_dir, level, message)
    line = "$(utc_text(now(UTC))) $level $message"
    println(line)
    try
        append_line(joinpath(data_dir, "logs", "recorder.log"), line)
    catch e
        println("Could not write to the log file: ", sprint(showerror, e))
    end
end

# Read config/settings.toml: where to save data, how often to check GDELT, how
# many missed batches to fetch at most, and the free-space limits (in GB).
function load_settings(path, root)
    isfile(path) || throw(HaltRecorder("The settings file $path was not found."))
    try
        config = TOML.parsefile(path)
        return (
            data_dir = abspath(root, get(config, "data_dir", "data")),  # an absolute path is used as it is
            poll_seconds = Float64(get(config, "poll_seconds", 60)),
            max_catchup_batches = max(1, Int(get(config, "max_catchup_batches", 672))),
            warn_free_gb = Float64(get(config, "warn_free_gb", 10)),
            stop_free_gb = Float64(get(config, "stop_free_gb", 2)),
        )
    catch e
        throw(HaltRecorder("The settings file $path could not be used: $(sprint(showerror, e))"))
    end
end

# Like load_filters, but any problem becomes a HaltRecorder: a missing file or
# one with no keywords cannot be fixed by starting again.
function load_filters_checked(path)
    isfile(path) || throw(HaltRecorder("The filter file $path was not found."))
    try
        return load_filters(path)
    catch e
        throw(HaltRecorder("The filter file $path cannot be used: $(sprint(showerror, e))"))
    end
end

# Free space, in bytes, on the disk that holds this folder.
free_bytes(path) = Base.Filesystem.diskstat(path).available

# Warn when space is getting low. Stop with a HaltRecorder when it is too low.
# The recorder never deletes saved data to make room.
function check_space(settings, free_space)
    free_gb = free_space(settings.data_dir) / 1e9
    if free_gb < settings.stop_free_gb
        throw(HaltRecorder("Only $(round(free_gb; digits = 2)) GB free. Stopping so the disk does not fill up."))
    end
    if free_gb < settings.warn_free_gb
        log_line(settings.data_dir, "WARN", "Disk space is low: $(round(free_gb; digits = 2)) GB free")
    end
end

# ---------------------------------------------------------------- Which batches are missing

# state/last_batch.txt holds the name of the newest batch that is finished, no
# matter which filter version was used. Everything after it is still to do.
last_batch_path(data_dir) = joinpath(data_dir, "state", "last_batch.txt")

function load_last_batch(data_dir)
    path = last_batch_path(data_dir)
    isfile(path) || return nothing
    name = String(strip(read(path, String)))
    if !occursin(GKG_NAME, name)
        throw(HaltRecorder("The file $path does not hold a batch name (it says '$(first(name, 60))'). " *
                           "Delete the file to start again from the newest batch."))
    end
    return name
end

save_last_batch(data_dir, name) = write_atomic(last_batch_path(data_dir), name * "\n")

# Batches we gave up on are listed here, with the reason.
function note_missing!(data_dir, text)
    append_line(joinpath(data_dir, "state", "missing_batches.txt"), "$(utc_text(now(UTC))) $text")
end

# The name GDELT gives the batch published at this time.
batch_name(time) = Dates.format(time, dateformat"yyyymmddHHMMSS") * ".gkg.csv.zip"

# The batches still to fetch, oldest first: every 15-minute slot after
# `last_done` up to and including `latest`. With nothing done yet, only the
# newest batch. If the two names are not a whole number of slots apart, GDELT
# is not following its usual schedule, so only the newest is returned.
function batches_after(last_done, latest)
    last_done === nothing && return [latest]
    gap = Dates.value(batch_time(latest) - batch_time(last_done))   # milliseconds
    gap <= 0 && return String[]
    gap % SLOT_MILLISECONDS == 0 || return [latest]
    start = batch_time(last_done)
    return [batch_name(start + Millisecond(step * SLOT_MILLISECONDS))
            for step in 1:(gap ÷ SLOT_MILLISECONDS)]
end

# ---------------------------------------------------------------- Progress and heartbeat

# The things that change while the recorder runs.
Base.@kwdef mutable struct Progress
    latest_available::Union{String,Nothing} = nothing   # newest batch GDELT lists
    last_done::Union{String,Nothing} = nothing          # newest batch we finished
    batches_saved::Int = 0
    batches_repeat::Int = 0       # already saved for these filters, so skipped
    batches_given_up::Int = 0     # missing from the saved data
    rows_total::Int = 0
    rows_matched::Int = 0
    rows_malformed::Int = 0
    cycles::Int = 0
    failures::Int = 0             # cycles in a row that failed
    state::String = "starting"
    started_at::DateTime = now(UTC)
    started_unix::Float64 = time()
    last_batch_unix::Float64 = time()                   # when a batch was last finished
    last_cycle_ok_unix::Union{Float64,Nothing} = nothing
    tries::Dict{String,Int} = Dict{String,Int}()        # failed cycles per batch
end

report(progress) = "cycles=$(progress.cycles) batches_saved=$(progress.batches_saved) " *
    "batches_repeat=$(progress.batches_repeat) given_up=$(progress.batches_given_up) " *
    "rows=$(progress.rows_total) matched=$(progress.rows_matched) " *
    "malformed=$(progress.rows_malformed) last_batch=$(progress.last_done)"

# The heartbeat is a TOML file (TOML ships with Julia, so no extra package is
# needed). It is rewritten under a temporary name and then renamed, so the
# watchdog sees either the old heartbeat or the new one, never half of one.
# A failure to write it is printed and otherwise ignored.
heartbeat_path(data_dir) = joinpath(data_dir, "state", "heartbeat.toml")

function write_heartbeat!(data_dir, fields)
    beat = Dict{String,Any}("time" => utc_text(now(UTC)), "unix" => time(), "pid" => getpid())
    merge!(beat, fields)
    filter!(pair -> pair.second !== nothing, beat)      # TOML has no "nothing"
    try
        write_atomic(heartbeat_path(data_dir), sprint(io -> TOML.print(io, beat; sorted = true)))
    catch e
        println("Could not write the heartbeat: ", sprint(showerror, e))
    end
end

# Write a heartbeat describing the recorder as it is now. `state` is one of
# starting, working, waiting, retrying, finished, stopped, halted or crashed.
function heartbeat!(data_dir, progress, state, filters, free_space)
    progress.state = state
    free_gb = try
        free_space(data_dir) / 1e9
    catch
        nothing
    end
    behind = progress.latest_available === nothing ? nothing :
             length(batches_after(progress.last_done, progress.latest_available))
    write_heartbeat!(data_dir, Dict{String,Any}(
        "state" => state,
        "started" => utc_text(progress.started_at),
        "uptime_seconds" => round(time() - progress.started_unix; digits = 1),
        "filter_version" => filters.version,
        "latest_available" => progress.latest_available,
        "latest_done" => progress.last_done,
        "behind_batches" => behind,
        "last_batch_unix" => progress.last_batch_unix,
        "last_cycle_ok_unix" => progress.last_cycle_ok_unix,
        "failures" => progress.failures,
        "free_gb" => free_gb,
        "counters" => Dict{String,Any}(
            "cycles" => progress.cycles, "batches_saved" => progress.batches_saved,
            "batches_repeat" => progress.batches_repeat,
            "batches_given_up" => progress.batches_given_up,
            "rows_total" => progress.rows_total, "rows_matched" => progress.rows_matched,
            "rows_malformed" => progress.rows_malformed)))
end

# ---------------------------------------------------------------- One copy at a time

pid_path(data_dir) = joinpath(data_dir, "state", "recorder.pid")

# True if `pid` is a running copy of this recorder. A stale file left by a
# crash names a process that is gone, or one that is not our script.
function recorder_running(pid)
    command = try
        read(pipeline(`ps -p $pid -o command=`; stderr = devnull), String)
    catch
        return false
    end
    return occursin("bin/run.jl", command)
end

# Record this process as the running copy. Stops (by HaltRecorder) when another
# live copy is already recorded, so two copies never write the same files.
function claim_lock!(data_dir; is_running = recorder_running)
    path = pid_path(data_dir)
    if isfile(path)
        other = tryparse(Int, strip(read(path, String)))
        if other !== nothing && other != getpid() && is_running(other)
            throw(HaltRecorder("Another copy of the recorder is already running (process $other)."))
        end
    end
    write_atomic(path, "$(getpid())\n")
end

# Remove the file, but only if it still names this process.
function release_lock!(data_dir)
    path = pid_path(data_dir)
    if isfile(path) && strip(read(path, String)) == string(getpid())
        rm(path; force = true)
    end
end

# ---------------------------------------------------------------- Handling batches

# Download for the long-running recorder: 3 tries, 10 seconds apart. Failed
# cycles are retried later anyway.
fetch_for_cycle(url) = fetch_bytes(url; attempts = 3, wait_seconds = 10)

# Errors that must not be turned into "this batch has a problem": stopping,
# our own disk problems, and the web problems handled separately.
passes_through(e) = e isa Union{InterruptException, HaltRecorder, FormatChanged, NetworkDown,
                                HttpStatus, BatchProblem, SystemError, Base.IOError}

# Get the zip for one batch. The newest batch is checked against the size and
# hash in GDELT's list. Older batches are not in that list, so they are only
# checked to be a zip file (and the zip's own checksums are checked when
# it is read). Returns the bytes and whether the hash was checked.
function download_batch(name, latest, fetch)
    try
        if name == latest.name
            bytes = fetch(latest.url)
            verify_download(bytes, latest.size, latest.md5)
            return bytes, true
        end
        bytes = fetch(FILE_PREFIX * name)
        if length(bytes) < 4 || bytes[1] != 0x50 || bytes[2] != 0x4b
            error("the download is not a zip file")
        end
        return bytes, false
    catch e
        passes_through(e) && rethrow()
        throw(BatchProblem(name, sprint(showerror, e)))
    end
end

# Mark a batch as finished (saved, skipped, or given up) and move on.
function finish_batch!(name, data_dir, progress)
    progress.last_done = name
    save_last_batch(data_dir, name)
    progress.last_batch_unix = time()
    delete!(progress.tries, name)
end

# Download, filter and save one batch, then mark it finished.
function handle_batch!(name, latest, filters, settings, progress, fetch, clock)
    data_dir = settings.data_dir
    zipbytes, verified = download_batch(name, latest, fetch)
    downloaded_at = clock()
    result = try
        process_zip(zipbytes, name, filters, data_dir; downloaded_at, md5_verified = verified)
    catch e
        passes_through(e) && rethrow()
        throw(BatchProblem(name, sprint(showerror, e)))
    end
    if result.status == :saved
        progress.batches_saved += 1
        progress.rows_total += result.total
        progress.rows_matched += result.matched
        progress.rows_malformed += result.malformed
        log_line(data_dir, "INFO", "Batch $name saved: rows=$(result.total) " *
                 "matched=$(result.matched) malformed=$(result.malformed)" *
                 (verified ? "" : " (not checked against GDELT's list)"))
    else
        progress.batches_repeat += 1
        log_line(data_dir, "INFO", "Batch $name was already saved for these filters. Skipped.")
    end
    finish_batch!(name, data_dir, progress)
    return result
end

# Stop trying a batch. It is missing from the saved data, and the log, the
# heartbeat and state/missing_batches.txt say so.
function give_up!(name, reason, data_dir, progress)
    log_line(data_dir, "WARN", "Giving up on batch $name: $reason. It is missing from the saved data.")
    note_missing!(data_dir, "$name $reason")
    progress.batches_given_up += 1
    finish_batch!(name, data_dir, progress)
end

# One check of GDELT: read the latest-file list and handle every batch after
# the last finished one, oldest first. A failure stops the cycle. The next
# cycle starts again at the same batch.
function run_cycle!(settings, filters, progress, fetch, clock, beat)
    data_dir = settings.data_dir
    listing = try
        parse_lastupdate(String(fetch(LATEST_URL)))
    catch e
        passes_through(e) && rethrow()
        throw(BatchProblem("lastupdate.txt", sprint(showerror, e)))
    end
    progress.latest_available = listing.name
    todo = batches_after(progress.last_done, listing.name)

    # After a very long stop, fetch only the newest batches and record the rest as missing.
    if length(todo) > settings.max_catchup_batches
        skipped = todo[1:end-settings.max_catchup_batches]
        todo = todo[end-settings.max_catchup_batches+1:end]
        text = "$(length(skipped)) batches from $(first(skipped)) to $(last(skipped)) " *
               "are too far back to catch up (limit $(settings.max_catchup_batches))"
        log_line(data_dir, "WARN", text * ". They are missing from the saved data.")
        note_missing!(data_dir, text)
        progress.batches_given_up += length(skipped)
        # Step the marker to just before the first batch we will fetch.
        finish_batch!(batch_name(batch_time(todo[1]) - Millisecond(SLOT_MILLISECONDS)), data_dir, progress)
    end
    if length(todo) > 1
        log_line(data_dir, "INFO", "Catching up: $(length(todo)) batches to fetch, up to $(last(todo))")
    end

    for name in todo
        beat("working")
        try
            handle_batch!(name, listing, filters, settings, progress, fetch, clock)
        catch e
            (e isa BatchProblem || e isa HttpStatus) || rethrow()
            progress.tries[name] = get(progress.tries, name, 0) + 1
            # An older batch that GDELT does not have is not going to appear.
            limit = (e isa HttpStatus && e.status == 404 && name != listing.name) ?
                    MAX_404_TRIES : MAX_BATCH_TRIES
            if progress.tries[name] >= limit
                give_up!(name, sprint(showerror, e), data_dir, progress)
            else
                log_line(data_dir, "INFO", "Batch $name has failed $(progress.tries[name]) time(s) in a row (limit $limit)")
                rethrow()
            end
        end
    end
end

# Pause for `seconds`, rewriting the heartbeat every few seconds so the
# watchdog can see that we are alive.
function wait_with_heartbeat(seconds, pause, beat, state)
    left = seconds
    while left > 0
        step = min(left, HEARTBEAT_EVERY)
        pause(step)
        left -= step
        left > 0 && beat(state)
    end
end

# ---------------------------------------------------------------- Running

# Run the recorder until you stop it (Control+C), or for `seconds` if given.
# Every `poll_seconds` it checks GDELT and handles every batch it has not
# finished yet, so batches missed while it was stopped are fetched too. When a
# cycle fails (no internet, GDELT error), it waits longer each time, up to 5
# minutes, and tries again. It stops with a HaltRecorder if it cannot go on:
# the disk is nearly full, or the file layout changed.
# `pause`, `clock`, `free_space` and `fetch` exist so the tests can replace
# waiting, time, the disk and the internet.
function run_recorder(filters_path, settings; seconds = nothing, pause = sleep,
                      clock = () -> now(UTC), free_space = free_bytes,
                      fetch = fetch_for_cycle)
    data_dir = settings.data_dir
    mkpath(data_dir)
    filters = load_filters_checked(filters_path)
    # Keep a copy of the filters used for each version.
    copy_path = joinpath(data_dir, "matches", filters.version, "filters.toml")
    isfile(copy_path) || write_atomic(copy_path, read(filters_path))
    check_space(settings, free_space)

    progress = Progress(last_done = load_last_batch(data_dir))
    beat = state -> heartbeat!(data_dir, progress, state, filters, free_space)
    log_line(data_dir, "INFO", "Recorder started. filter_version=$(filters.version)")
    if progress.last_done === nothing
        log_line(data_dir, "INFO", "No earlier batch recorded: starting with the newest batch")
    else
        log_line(data_dir, "INFO", "Last finished batch: $(progress.last_done)")
    end
    beat("starting")

    deadline = seconds === nothing ? Inf : time() + seconds
    while time() < deadline
        check_space(settings, free_space)
        progress.cycles += 1
        wait_seconds = settings.poll_seconds
        state = "waiting"
        try
            run_cycle!(settings, filters, progress, fetch, clock, beat)
            progress.failures = 0
            progress.last_cycle_ok_unix = time()
            removed = prune_backup(data_dir, filters; now_utc = clock())
            isempty(removed) || log_line(data_dir, "INFO", "Removed $(length(removed)) old backup zip(s)")
        catch e
            (e isa InterruptException || e isa HaltRecorder) && rethrow()
            if e isa FormatChanged
                throw(HaltRecorder(sprint(showerror, e)))
            end
            e isa Union{NetworkDown, HttpStatus, BatchProblem} || rethrow()
            progress.failures += 1
            wait_seconds = min(30.0 * 2.0^min(progress.failures - 1, 10), LONGEST_WAIT)
            state = "retrying"
            log_line(data_dir, "WARN", sprint(showerror, e))
            log_line(data_dir, "INFO", "Trying again in $wait_seconds second(s)")
        end
        beat(state)
        if time() < deadline
            wait_with_heartbeat(min(wait_seconds, max(deadline - time(), 0.0)), pause, beat, state)
        end
    end

    log_line(data_dir, "INFO", "Recorder finished. $(report(progress))")
    beat("finished")
    return (cycles = progress.cycles, batches_saved = progress.batches_saved,
            batches_repeat = progress.batches_repeat, given_up = progress.batches_given_up,
            rows_matched = progress.rows_matched, last_batch = progress.last_done)
end

# Turn the end of a run into an exit code, and record it in the log and the
# heartbeat. 0 means do not restart: it was stopped on purpose (Control+C), or
# it halted because starting again cannot help. 1 means it crashed, so the
# restart service may try again. `data_dir` is `nothing` when no data folder is
# known.
function end_run!(data_dir, error)
    if error isa InterruptException
        state, code, message = "stopped", 0, "Stopped by Control+C."
    elseif error isa HaltRecorder
        state, code, message = "halted", 0, "Halted: $(rstrip(error.reason, '.')). Fix this, then start the recorder again."
    else
        detail = first(sprint(showerror, error, catch_backtrace()), 2000)
        state, code, message = "crashed", 1, "Crashed: $detail"
    end
    if data_dir === nothing
        println(message)
    else
        log_line(data_dir, state == "stopped" ? "INFO" : "ERROR", message)
        write_heartbeat!(data_dir, Dict{String,Any}("state" => state, "reason" => message))
    end
    return code
end

# What bin/run.jl does: load the settings, claim the one-copy lock, run, and
# turn the outcome into an exit code (see `end_run!`). `args[1]`, if given, is
# the number of seconds to run.
function main(root, args)
    data_dir = nothing      # set only once this copy owns the data folder
    try
        seconds = isempty(args) ? nothing : tryparse(Float64, args[1])
        if !isempty(args) && seconds === nothing
            throw(HaltRecorder("'$(args[1])' is not a number of seconds. Use, for example: bin/run.jl 120"))
        end
        settings = load_settings(joinpath(root, "config", "settings.toml"), root)
        mkpath(settings.data_dir)
        claim_lock!(settings.data_dir)
        data_dir = settings.data_dir
        try
            result = run_recorder(joinpath(root, "config", "filters.toml"), settings;
                                  seconds = seconds)
            println(result)
        finally
            release_lock!(data_dir)
        end
        return 0
    catch e
        return end_run!(data_dir, e)
    end
end

end
