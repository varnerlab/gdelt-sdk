# =============================================================================
# GdeltSDK | the files of the recorder
# =============================================================================
# The recorder writes everything under one data folder:
#
#   raw_zips/<stamp>.gkg.csv.zip              the GKG zip as GDELT published it, kept
#                                             as a backup for seven days
#   matches/<version>/<stamp>.gkg.tsv.gz      the rows of the batch that match the
#                                             filters, as GDELT wrote them
#   matches/<version>/<stamp>.meta.toml       the description of the batch: the
#                                             times, the filter version, the counts
#   matches/<version>/filters.toml            the filter file of that version
#   state/last_batch.txt                      the checkpoint: the newest batch that
#                                             is finished
#   state/off_grid.tsv                        pending batches listed between quarter-hour slots
#   state/missing_batches.txt                 the batches that the recorder gave up on
#   state/heartbeat.toml                      rewritten every 15 seconds; the
#                                             watchdog reads it (see Watchdog.jl)
#   state/recorder.lock                       the persistent file on which writers take the OS lock
#   state/recorder.pid                        the PID of the current owner
#   logs/recorder.log                         what the recorder did
#
# The stamp is the 14 digits of the batch, yyyymmddHHMMSS in UTC, and the
# version is the version of the filters (see Filter.jl).
#
# Two rules hold for every file of this list. A file is written under a
# temporary name and then renamed, so a reader sees the old file or the new
# file and never a half-written file. And a batch is complete only when its
# description names the batch and its gzip holds as many rows as the
# description counts; the description is written last.
# =============================================================================

# --- TYPES BELOW HERE ----------------------------------------------------------------------------------------- #
"""
    struct GdeltRecorderHalt <: Exception

The error that ends a recorder when starting the recorder again at once cannot
help: a disk that is nearly full, a settings file or a filter file that cannot
be used, a damaged checkpoint, a GKG file whose format changed, or another
recorder that already holds the data folder.

A person has to fix the cause of every halt but one. A data folder that another
recorder holds is free again when that recorder ends, so the halt for a held
data folder has `retry` set to `true`.

The script `scripts/record.jl` ends with the exit code `0` after a halt that a
person has to fix, so that a service that restarts the recorder after a crash
does not restart it. After a halt with `retry`, the script ends with the exit
code `75`, and the service starts the recorder again.

### Fields
- `reason::String`: what stopped the recorder, and what to fix.
- `retry::Bool`: whether a later start of the recorder can work with nothing fixed.
"""
struct GdeltRecorderHalt <: Exception
    reason::String
    retry::Bool
end

"""
    GdeltRecorderHalt(reason::AbstractString) -> GdeltRecorderHalt

A halt that a person has to fix: the `retry` field is `false`.
"""
function GdeltRecorderHalt(reason::AbstractString)::GdeltRecorderHalt
    return GdeltRecorderHalt(String(reason), false);
end

"""
    Base.showerror(io::IO, halt::GdeltRecorderHalt)

Print the reason of the halt.
"""
function Base.showerror(io::IO, halt::GdeltRecorderHalt)
    print(io, halt.reason);
end

"""
    struct _GdeltBatchProblem <: Exception

One batch cannot be used: the download has the wrong size or the wrong hash,
the download is not a zip that can be read, or the file in the zip holds no
rows. A later request for the batch may succeed. After several failures the
recorder gives up on the batch.

### Fields
- `name::String`: the file name of the batch, e.g. `"20261212124500.gkg.csv.zip"`.
- `detail::String`: what is wrong with the batch.
"""
struct _GdeltBatchProblem <: Exception
    name::String
    detail::String
end

"""
    Base.showerror(io::IO, problem::_GdeltBatchProblem)

Print the name of the batch and what is wrong with the batch.
"""
function Base.showerror(io::IO, problem::_GdeltBatchProblem)
    print(io, "Problem with $(problem.name): $(problem.detail)");
end

"""
    struct _GdeltFormatChanged <: Exception

Every row of a GKG file has the wrong number of columns. GDELT probably changed
the layout of the file, so a person has to update the code. The recorder halts.

### Fields
- `message::String`: the name of the batch, and what the recorder found.
"""
struct _GdeltFormatChanged <: Exception
    message::String
end

"""
    Base.showerror(io::IO, change::_GdeltFormatChanged)

Print the message of the format change.
"""
function Base.showerror(io::IO, change::_GdeltFormatChanged)
    print(io, change.message);
end

"""
    struct _RecorderLock

The open file carrying the operating system lock and the PID file identifying
its owner. The PID file is removed before the operating system lock is released.
"""
struct _RecorderLock
    guard::Base.Filesystem.File
    pidfile::Pidfile.LockMonitor
end
# --- TYPES ABOVE HERE ----------------------------------------------------------------------------------------- #

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the file name of the English GKG zip of one batch: the 14 digits of the stamp, then .gkg.csv.zip -
const _GKG_ZIP_NAME = r"^\d{14}\.gkg\.csv\.zip$";

# how long the recorder keeps a backup zip, in days -
const _BACKUP_DAYS = 7;

# === NAMES, TIMES, AND PATHS BELOW HERE ====================================== #
"""
    _batch_time(name::AbstractString) -> Union{Nothing,DateTime}

The time in the file name of a batch, e.g. `DateTime(2026, 12, 12, 12, 45)` for
`"20261212124500.gkg.csv.zip"`. The time is the label of the batch. The time is
not when an article was published, and not when GDELT published the file.

Returns `nothing` when `name` is not the name of an English GKG zip, or when
the 14 digits of `name` do not name a real time, e.g. month `13`.
"""
function _batch_time(name::AbstractString)::Union{Nothing,DateTime}

    if (occursin(_GKG_ZIP_NAME, name) == false)
        return nothing;
    end

    return _stamp_datetime(String(SubString(name, 1, 14)));
end

"""
    _batch_name(time::DateTime) -> String

The file name that GDELT gives the English GKG zip of the batch of `time`.
"""
function _batch_name(time::DateTime)::String
    return format(time, _GDELT_STAMP_FORMAT) * ".gkg.csv.zip";
end

"""
    _utc_text(time::DateTime) -> String

The time `time` as the recorder writes a time in its files, e.g. `"2026-12-12T12:45:00Z"`.
"""
function _utc_text(time::DateTime)::String
    return format(time, dateformat"yyyy-mm-ddTHH:MM:SS") * "Z";
end

"""
    _backup_path(data_dir::AbstractString, name::AbstractString) -> String

The path of the backup zip of the batch `name`.
"""
function _backup_path(data_dir::AbstractString, name::AbstractString)::String
    return joinpath(data_dir, "raw_zips", name);
end

"""
    _matches_path(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString) -> String

The path of the gzip that holds the rows of the batch `name` that match `filters`.
"""
function _matches_path(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString)::String
    return joinpath(data_dir, "matches", filters.version, SubString(name, 1, 14) * ".gkg.tsv.gz");
end

"""
    _meta_path(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString) -> String

The path of the description of the batch `name` for the version of `filters`.
"""
function _meta_path(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString)::String
    return joinpath(data_dir, "matches", filters.version, SubString(name, 1, 14) * ".meta.toml");
end

"""
    _checkpoint_path(data_dir::AbstractString) -> String

The path of the checkpoint, `state/last_batch.txt`.
"""
function _checkpoint_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "last_batch.txt");
end

"""
    _lock_path(data_dir::AbstractString) -> String

The path of the owner’s PID file, `state/recorder.pid`.
"""
function _lock_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "recorder.pid");
end

# === WRITING A FILE BELOW HERE =============================================== #
"""
    _write_atomic(path::AbstractString, content::Union{Vector{UInt8},AbstractString}; sync::Bool = true) -> Nothing

Save `content` as the file `path`: write the content under the temporary name
`path * ".part"`, then rename the temporary file to `path`. The rename replaces
an existing file in one step, so a reader of `path` sees the old content or the
new content, and `path` never goes missing. Makes the folder of `path` when the
folder does not exist.

With `sync = true`, the operating system is asked to write the content to the
disk before the rename. Without that request, a power cut soon after the rename
can leave a file with the new name and no content. The heartbeat is written
with `sync = false`: the heartbeat is rewritten every 15 seconds, and a
heartbeat that is lost in a power cut is replaced at the next start. On Windows
the request is not made.
"""
function _write_atomic(path::AbstractString, content::Union{Vector{UInt8},AbstractString};
    sync::Bool = true)::Nothing

    mkpath(dirname(path));

    temporary = path * ".part";
    file = open(temporary, "w");
    try
        write(file, content);
        flush(file);
        if (sync == true && Sys.iswindows() == false)
            ccall(:fsync, Cint, (Cint,), fd(file));
        end
    finally
        close(file);
    end
    Base.Filesystem.rename(temporary, path);

    return nothing;
end

"""
    _append_line(path::AbstractString, line::AbstractString) -> Nothing

Add `line` to the end of the text file `path`, and flush the line to disk
before returning. Makes the file and its folder when they do not exist.
"""
function _append_line(path::AbstractString, line::AbstractString)::Nothing

    mkpath(dirname(path));

    io = open(path, "a");
    try
        println(io, line);
        flush(io);
    finally
        close(io);
    end

    return nothing;
end

"""
    _toml_text(data::AbstractDict) -> String

The dictionary `data` as TOML text, with the keys in alphabetical order.
"""
function _toml_text(data::AbstractDict)::String

    io = IOBuffer();
    TOML.print(io, data; sorted = true);

    return String(take!(io));
end

"""
    _log_line(data_dir::AbstractString, level::String, message::AbstractString) -> Nothing

Print one line, and add the line to `logs/recorder.log`. The line holds the
time in UTC, the level (`INFO`, `WARN`, or `ERROR`), and `message`. When the log
file cannot be written, e.g. on a full disk, the line is still printed.
"""
function _log_line(data_dir::AbstractString, level::String, message::AbstractString)::Nothing

    line = "$(_utc_text(now(UTC))) $(level) $(message)";
    println(line);

    try
        _append_line(joinpath(data_dir, "logs", "recorder.log"), line);
    catch exception
        println("Could not write to the log file: ", sprint(showerror, exception));
    end

    return nothing;
end

# === ONE BATCH BELOW HERE ==================================================== #
"""
    _verify_download(name::AbstractString, bytes::Vector{UInt8}, expected_size::Int, expected_md5::AbstractString) -> Nothing

Check a downloaded zip against the size and the MD5 hash that GDELT's list of
the newest files gives for the zip. The check catches a download that is
incomplete or damaged. The check does not prove who sent the bytes.

### Throws
- `_GdeltBatchProblem`: when the size or the hash differs.
"""
function _verify_download(name::AbstractString, bytes::Vector{UInt8}, expected_size::Int,
    expected_md5::AbstractString)::Nothing

    if (length(bytes) != expected_size)
        throw(_GdeltBatchProblem(String(name), "the download has $(length(bytes)) bytes, and GDELT's " *
            "list gives $(expected_size) bytes"));
    end

    if (bytes2hex(md5(bytes)) != lowercase(expected_md5))
        throw(_GdeltBatchProblem(String(name), "the MD5 hash of the download differs from the hash in " *
            "GDELT's list"));
    end

    return nothing;
end

"""
    _unzip_batch(name::AbstractString, zipbytes::Vector{UInt8}) -> Vector{UInt8}

The bytes of the GKG file inside the zip of the batch `name`. Reading the file
checks the CRC of the zip entry, so a zip that was damaged on the way fails here.

### Throws
- `_GdeltBatchProblem`: when `zipbytes` is not a zip, when the zip is damaged, or when the zip does not hold exactly one file.
"""
function _unzip_batch(name::AbstractString, zipbytes::Vector{UInt8})::Vector{UInt8}

    # only the errors of the zip library and of the decompression become a
    # problem with the batch. Any other error is a defect of this code, and
    # must not be recorded as a bad batch -
    try
        return _unzip_single(zipbytes);
    catch exception
        if (isa(exception, ArgumentError) == true || isa(exception, ZlibError) == true)
            throw(_GdeltBatchProblem(String(name), "the download is not a zip that can be read: " *
                first(sprint(showerror, exception), 200)));
        end
        rethrow();
    end
end

"""
    _is_complete(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString) -> Bool

Whether the batch `name` is complete for the version of `filters`. A batch is
complete when all of this holds:

- The description of the batch exists, is TOML, and names the batch under `source_file`.
- The gzip of the matching rows exists and can be read to its end.
- The gzip holds as many rows as the description gives under `matched_rows`.

A description alone does not make a batch complete, because the gzip can be
lost, emptied, or cut short while the description survives, e.g. in a power
cut. The backup of a batch that is not complete is kept, and the recorder
saves the batch again.
"""
function _is_complete(data_dir::AbstractString, filters::GdeltFilters, name::AbstractString)::Bool

    matches = _matches_path(data_dir, filters, name);
    meta = _meta_path(data_dir, filters, name);
    if (isfile(matches) == false || isfile(meta) == false)
        return false;
    end

    # the description is the description of this batch, and gives the number of rows -
    info = TOML.tryparsefile(meta);
    if (isa(info, TOML.ParserError) == true)
        return false;
    end
    if (get(info, "source_file", nothing) != name)
        return false;
    end
    matched_rows = get(info, "matched_rows", nothing);
    if (isa(matched_rows, Integer) == false || isa(matched_rows, Bool) == true)
        return false;
    end

    # the gzip can be read to its end. Each row ends with a line feed -
    rows = UInt8[];
    try
        rows = transcode(GzipDecompressor, read(matches));
    catch
        return false;
    end

    return (count(==(UInt8('\n')), rows) == matched_rows);
end

"""
    _read_backup(data_dir::AbstractString, name::AbstractString) -> Union{Nothing,Vector{UInt8}}

The bytes of the backup zip of the batch `name`, when the backup exists and its
GKG file can be read, which checks the CRC of the zip entry. Returns `nothing`
when the data folder has no backup of the batch, or when the backup is damaged.
"""
function _read_backup(data_dir::AbstractString, name::AbstractString)::Union{Nothing,Vector{UInt8}}

    path = _backup_path(data_dir, name);
    if (isfile(path) == false)
        return nothing;
    end

    zipbytes = read(path);
    try
        _unzip_batch(name, zipbytes);
    catch exception
        if (isa(exception, _GdeltBatchProblem) == true)
            return nothing;
        end
        rethrow();
    end

    return zipbytes;
end

"""
    _store_batch!(zipbytes::Vector{UInt8}, name::AbstractString, filters::GdeltFilters, data_dir::AbstractString;
        downloaded_at::DateTime = now(UTC), md5_verified::Bool = false) -> NamedTuple

Save one batch: filter the rows of its GKG file, keep the zip as a backup, and
write the matching rows and the description of the batch.

The steps, in order. A failure at one step leaves the files of the earlier steps:

1. A batch that is already complete for the version of `filters` is skipped.
2. The GKG file is read from the zip. A zip that cannot be read is never written to disk.
3. The rows are filtered. A file with no rows is an error, and its zip is not kept: a backup of the batch is removed, so that the next cycle downloads the zip again.
4. The zip is written to `raw_zips/`, unless the same bytes are already there. A backup that holds other bytes, e.g. a damaged zip, is replaced. A file whose rows all have the wrong number of columns is an error after this step, so that a change of the format cannot pass for "no matches", and the zip is there for a person to look at.
5. The matching rows are written as a gzip. A batch with no matching row gets a gzip that holds nothing.
6. The description is written. The description is written last, because the description marks the batch as complete.

### Arguments
- `zipbytes::Vector{UInt8}`: the bytes of the zip.
- `name::AbstractString`: the file name of the batch, e.g. `"20261212124500.gkg.csv.zip"`.
- `filters::GdeltFilters`: the filters.
- `data_dir::AbstractString`: the data folder.
- `downloaded_at::DateTime`: when the zip was downloaded, in UTC, by the clock of this computer.
- `md5_verified::Bool`: whether the caller checked the zip against the size and the hash of GDELT's list. The default is `false`: only a caller that made the check may say so.

### Returns
- `NamedTuple`: with the fields `status::Symbol` (`:saved` or `:skipped`), `total::Int` (the rows of the file), `matched::Int` (the rows saved), and `malformed::Int` (the rows with the wrong number of columns). The three counts are `0` for a batch that is skipped.

### Throws
- `ArgumentError`: when `name` is not the name of an English GKG zip.
- `_GdeltBatchProblem`: when the zip cannot be read, or the GKG file holds no rows.
- `_GdeltFormatChanged`: when every row has the wrong number of columns.
"""
function _store_batch!(zipbytes::Vector{UInt8}, name::AbstractString, filters::GdeltFilters,
    data_dir::AbstractString; downloaded_at::DateTime = now(UTC), md5_verified::Bool = false)::NamedTuple

    batch_time = _batch_time(name);
    if (isnothing(batch_time) == true)
        throw(ArgumentError("$(repr(name)) is not the name of a GKG zip, e.g. \"20261212124500.gkg.csv.zip\"."));
    end

    # step 1: nothing to do for a batch that is complete -
    if (_is_complete(data_dir, filters, name) == true)
        return (status = :skipped, total = 0, matched = 0, malformed = 0);
    end

    # step 2: read the GKG file, which checks the zip -
    data = _unzip_batch(name, zipbytes);

    # step 3: filter the rows. A zip with no rows is not kept, so that the next cycle asks GDELT again -
    backup = _backup_path(data_dir, name);
    rows = _filter_rows(data, filters);
    if (rows.total == 0)
        rm(backup; force = true);
        throw(_GdeltBatchProblem(String(name), "the GKG file holds no rows"));
    end

    # step 4: keep the zip. The bytes just passed the check, so they replace a backup that differs -
    if (isfile(backup) == false || filesize(backup) != length(zipbytes) || read(backup) != zipbytes)
        _write_atomic(backup, zipbytes);
    end
    if (rows.malformed == rows.total)
        throw(_GdeltFormatChanged("No readable rows in $(name): every row has the wrong number of " *
            "columns. GDELT may have changed the format of the GKG file."));
    end

    # step 5: the matching rows, one per line, as a gzip -
    output = IOBuffer();
    for line ∈ rows.matched
        write(output, line, '\n');
    end
    _write_atomic(_matches_path(data_dir, filters, name), transcode(GzipCompressor, take!(output)));

    # step 6: the description, written last -
    info = Dict{String,Any}(
        "source_file" => String(name),
        "batch_time_utc" => _utc_text(batch_time),
        "downloaded_at_utc" => _utc_text(downloaded_at),
        "filter_version" => filters.version,
        "total_rows" => rows.total,
        "matched_rows" => length(rows.matched),
        "malformed_rows" => rows.malformed,
        "md5_verified" => md5_verified,
    );
    _write_atomic(_meta_path(data_dir, filters, name), _toml_text(info));

    return (status = :saved, total = rows.total, matched = length(rows.matched), malformed = rows.malformed);
end

"""
    _prune_backups!(data_dir::AbstractString, filters::GdeltFilters; now_utc::DateTime = now(UTC),
        days::Int = 7) -> Vector{String}

Delete the backup zips that are no longer needed. A backup is deleted only when
the time of its batch is more than `days` days before `now_utc`, and the batch
is complete for the version of `filters`. The matching rows are never deleted.

A file of `raw_zips/` that is not named like a GKG zip, or whose 14 digits are
not a real time, stays where the file is.

### Returns
- `Vector{String}`: the names of the backups that were deleted.
"""
function _prune_backups!(data_dir::AbstractString, filters::GdeltFilters; now_utc::DateTime = now(UTC),
    days::Int = _BACKUP_DAYS)::Vector{String}

    removed = String[];

    folder = joinpath(data_dir, "raw_zips");
    if (isdir(folder) == false)
        return removed;
    end

    for name ∈ readdir(folder)

        batch_time = _batch_time(name);
        if (isnothing(batch_time) == true)
            continue;
        end

        if (batch_time < now_utc - Day(days) && _is_complete(data_dir, filters, name) == true)
            rm(joinpath(folder, name));
            push!(removed, name);
        end
    end

    return removed;
end

"""
    _odd_backup_names(data_dir::AbstractString) -> Vector{String}

The files of `raw_zips/` that are named like a GKG zip and whose 14 digits are
not a real time, e.g. `"20261301000000.gkg.csv.zip"`. The recorder never prunes
such a file, and says so in the log when a run starts.
"""
function _odd_backup_names(data_dir::AbstractString)::Vector{String}

    odd = String[];

    folder = joinpath(data_dir, "raw_zips");
    if (isdir(folder) == false)
        return odd;
    end

    for name ∈ readdir(folder)
        if (occursin(_GKG_ZIP_NAME, name) == true && isnothing(_batch_time(name)) == true)
            push!(odd, name);
        end
    end

    return odd;
end

# === THE CHECKPOINT AND THE MISSING BATCHES BELOW HERE ======================= #
"""
    _load_checkpoint(data_dir::AbstractString) -> Union{Nothing,String}

The name of the newest batch that is finished, from `state/last_batch.txt`, or
`nothing` when the data folder has no checkpoint. Every batch after the
checkpoint is still to do, whatever the version of the filters.

### Throws
- `GdeltRecorderHalt`: when the file does not hold the name of a GKG zip, or when the 14 digits of the name are not a real time. The reason names the file.
"""
function _load_checkpoint(data_dir::AbstractString)::Union{Nothing,String}

    path = _checkpoint_path(data_dir);
    if (isfile(path) == false)
        return nothing;
    end

    name = String(strip(read(path, String)));
    if (isnothing(_batch_time(name)) == true)
        throw(GdeltRecorderHalt("The file $(path) does not hold the name of a batch: the file says " *
            "$(repr(first(name, 60))), and a batch name is 14 digits that name a date and a time, " *
            "then .gkg.csv.zip. Delete the file to start again from the newest batch."));
    end

    return name;
end

"""
    _save_checkpoint!(data_dir::AbstractString, name::AbstractString) -> Nothing

Write `name` to `state/last_batch.txt` as the newest batch that is finished.
"""
function _save_checkpoint!(data_dir::AbstractString, name::AbstractString)::Nothing
    return _write_atomic(_checkpoint_path(data_dir), name * "\n");
end

"""
    _off_grid(name::AbstractString) -> Bool

Whether a valid batch filename falls between two quarter-hour slots.
"""
function _off_grid(name::AbstractString)::Bool
    stamp = _batch_time(name);
    return stamp != floor(stamp, Minute(15));
end

"""
    _save_off_grid!(data_dir, expected) -> Nothing

Save the name, size, and MD5 of each pending batch that cannot be reconstructed
from the quarter-hour schedule. The caller holds the data directory lock.
"""
function _save_off_grid!(data_dir::AbstractString, expected::Dict{String,Tuple{Int,String}})::Nothing

    path = joinpath(data_dir, "state", "off_grid.tsv");
    rows = String[];
    for (name, (bytes, md5)) ∈ expected
        if (_off_grid(name) == true)
            push!(rows, "$(name)\t$(bytes)\t$(md5)\n");
        end
    end
    if (isempty(rows) == true)
        rm(path; force = true);
    else
        _write_atomic(path, join(sort!(rows)));
    end
    return nothing;
end

"""
    _load_off_grid!(data_dir, expected, last_done) -> Nothing

Restore the inventory entries needed for retries. A checkpoint can reach disk
before its finished entries are removed, so discard entries through `last_done`.
A damaged entry halts the recorder before it can advance past a lost batch.
"""
function _load_off_grid!(data_dir::AbstractString, expected::Dict{String,Tuple{Int,String}},
    last_done::Union{Nothing,String})::Nothing

    path = joinpath(data_dir, "state", "off_grid.tsv");
    if (isfile(path) == false)
        return nothing;
    end
    finished = false;
    rows = readlines(path);
    if (isempty(rows) == true)
        throw(GdeltRecorderHalt("The pending batch file $(path) is empty. Restore it before restarting the recorder."));
    end
    for (line_number, line) ∈ enumerate(rows)
        fields = split(line, '\t');
        if (length(fields) == 3)
            name, size_text, md5 = fields;
            bytes = tryparse(Int, size_text);
            stamp = _batch_time(name);
            if (isnothing(stamp) == false && stamp != floor(stamp, Minute(15)) &&
                isnothing(bytes) == false && bytes > 0 && occursin(_MD5_TEXT, md5) == true)
                if (isnothing(last_done) == true || name > last_done)
                    expected[String(name)] = (bytes, String(md5));
                else
                    finished = true;
                end
                continue;
            end
        end
        throw(GdeltRecorderHalt("Invalid batch entry on line $(line_number) of $(path). " *
            "Restore the pending filename, size, and MD5 before restarting the recorder."));
    end
    if (finished == true)
        _save_off_grid!(data_dir, expected);
    end
    return nothing;
end

"""
    _note_missing!(data_dir::AbstractString, text::AbstractString) -> Nothing

Add a line to `state/missing_batches.txt`, the list of the batches that the
recorder gave up on: the time in UTC, then `text`, which names the batch or the
range of batches and gives the reason.

The line is not added when the last line of the file already holds `text`. A
recorder that is stopped after this line is written and before the checkpoint
moves writes the same line again at its next start.
"""
function _note_missing!(data_dir::AbstractString, text::AbstractString)::Nothing

    path = joinpath(data_dir, "state", "missing_batches.txt");

    if (isfile(path) == true)
        lines = readlines(path);
        if (isempty(lines) == false && endswith(lines[end], " " * text) == true)
            return nothing;
        end
    end

    return _append_line(path, "$(_utc_text(now(UTC))) $(text)");
end

# === THE LOCK BELOW HERE ===================================================== #
"""
    _lock_holder(path::AbstractString) -> Tuple{Int,Bool}

Read the lock file `path`: the process id that the file names, and whether a
process with that id runs on this computer. A file that cannot be read gives
`(0, false)`.
"""
function _lock_holder(path::AbstractString)::Tuple{Int,Bool}

    try
        pid, hostname, _ = Pidfile.parse_pidfile(path);
        return (Int(pid), Pidfile.isvalidpid(hostname, pid));
    catch
        return (0, false);
    end
end

"""
    _try_guard(guard::Base.Filesystem.File) -> Bool

Claim the open file without waiting. Return `false` on contention and report
other operating system errors so that an unsupported filesystem fails closed.
Closing the handle releases the lock, including when the owner process dies.
"""
function _try_guard(guard::Base.Filesystem.File)::Bool

    if Sys.iswindows()
        # LockFile reserves the first byte, including on an empty file -
        result = ccall(:LockFile, stdcall, Cint, (Ptr{Cvoid}, UInt32, UInt32, UInt32, UInt32),
            fd(guard), 0, 0, 1, 0);
        if (result != 0)
            return true;
        end
        code = Base.Libc.GetLastError();
        if (code == 33) # ERROR_LOCK_VIOLATION -
            return false;
        end
        Base.windowserror("locking the recorder data folder", code);
    end

    # flock uses LOCK_EX (2) and LOCK_NB (4) for a nonblocking exclusive lock -
    result = ccall(:flock, Cint, (Cint, Cint), fd(guard), 2 | 4);
    if (result == 0)
        return true;
    end
    code = Base.Libc.errno();
    if (code == Base.Libc.EAGAIN)
        return false;
    end
    Base.systemerror("locking the recorder data folder", code);
end

"""
    _held_folder(data_dir, pid) -> GdeltRecorderHalt

Make the retryable halt for a competing writer. The PID can still be unknown
when a new owner has claimed the guard and is publishing its PID file.
"""
function _held_folder(data_dir::AbstractString, pid::Int)::GdeltRecorderHalt

    owner = "";
    if (pid > 0)
        owner = " (process $(pid))";
    end
    return GdeltRecorderHalt("Another recorder already holds the data folder $(data_dir)$(owner). " *
        "Stop that recorder first.", true);
end

"""
    _claim_lock!(data_dir::AbstractString) -> _RecorderLock

Claim `state/recorder.lock` for the lifetime of the writer before inspecting
or recovering `state/recorder.pid`. The guard stays on disk between runs so
all contenders lock the same file. Its age has no bearing on ownership.
The PID file also honors an active recorder from an earlier SDK version.

### Throws
- `GdeltRecorderHalt`: another writer owns the data folder and a later start may retry.
"""
function _claim_lock!(data_dir::AbstractString)::_RecorderLock

    path = _lock_path(data_dir);
    state = mkpath(dirname(path));
    flags = Base.Filesystem.JL_O_RDWR | Base.Filesystem.JL_O_CREAT | Base.Filesystem.JL_O_CLOEXEC;
    guard = Base.Filesystem.open(joinpath(state, "recorder.lock"), flags, 0o600);
    try
        if (_try_guard(guard) == false)
            pid, _ = _lock_holder(path);
            throw(_held_folder(data_dir, pid));
        end

        # PID-only locks from earlier versions still exclude a running owner -
        marker = Pidfile.trymkpidlock(path);
        if (marker === false)
            pid, alive = _lock_holder(path);
            if (alive == true)
                throw(_held_folder(data_dir, pid));
            end
            rm(path; force = true);
            marker = Pidfile.trymkpidlock(path);
            if (marker === false)
                pid, _ = _lock_holder(path);
                throw(_held_folder(data_dir, pid));
            end
        end
        return _RecorderLock(guard, marker);
    catch
        close(guard);
        rethrow();
    end
end

"""
    _release_lock!(lock::_RecorderLock) -> Nothing

Remove the owner's PID file, then close the guard. Both handles can be closed twice.
"""
function _release_lock!(lock::_RecorderLock)::Nothing

    try
        close(lock.pidfile);
    finally
        close(lock.guard);
    end
    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
