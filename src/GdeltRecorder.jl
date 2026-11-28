# GDELT recorder: collects one batch of news records per run.
#
# The steps, in the order run_once (at the bottom) performs them:
#   1. Load the keywords and theme codes from the filter file.
#   2. Read GDELT's latest-file list to find the newest English GKG file.
#   3. Download that zip, then check its size and MD5 hash.
#   4. Keep a backup of the zip, and keep only the rows that match the filters.
#   5. Save those rows (compressed) plus a small file describing the batch.
#   6. Delete backup zips that are old enough and already processed.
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
function process_zip(zipbytes, name, filters, data_dir; downloaded_at = now(UTC))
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
    # If there are no rows, or every row has the wrong number of columns, stop
    # with an error. Otherwise a format change could look like "no matches".
    if rows.total == 0 || rows.malformed == rows.total
        error("No readable rows in $name. The file format may have changed.")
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

# Run a web request, and if it fails, wait and try again: up to 6 tries,
# 30 seconds apart. Only web request errors are retried. Any other error, or a
# failure on the last try, stops the run. The extra settings (pause and
# can_retry) let the tests run without really waiting.
function with_retries(action; attempts = 6, wait_seconds = 30, pause = sleep,
                      can_retry = e -> e isa Downloads.RequestError)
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

# Download a web address into memory, with retries. Each try has a
# 120-second time limit.
fetch_bytes(url) = with_retries() do
    take!(Downloads.download(url, IOBuffer(); timeout = 120))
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

end
