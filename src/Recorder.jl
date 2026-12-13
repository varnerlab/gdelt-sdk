# =============================================================================
# GdeltSDK | the recorder
# =============================================================================
# GDELT publishes a batch of files about every 15 minutes. The recorder saves,
# for each batch, the rows of the English GKG file that match the filters of
# config/filters.toml, unattended, for as long as the recorder is left running.
#
# One cycle of the recorder:
#
#   1. Read GDELT's list of the newest files, and find the newest GKG zip.
#   2. Combine the quarter-hour slots after the checkpoint with the pending
#      batches GDELT listed between slots. Keep the newest batches allowed
#      by the catch-up limit.
#   3. For each pending batch, oldest first: download the zip (the newest batch
#      is checked against the size and the hash of GDELT's list), keep the zip
#      as a backup, save the matching rows, and move the checkpoint.
#   4. Delete the backups that are older than seven days.
#
# A cycle that fails ends there, and the next cycle starts again at the same
# batch, after a wait that doubles from 30 seconds up to 5 minutes. What the
# recorder does about a failure depends on the kind of failure:
#
#   no answer, or an HTTP status     GDELT, the internet, or a proxy on the way is
#   other than 404 and 410, e.g.     down or refuses the request. The answer says
#   429, 503, or 403                 nothing about the batch. The recorder waits and
#                                    tries again, for as long as it takes.
#   a list of the newest files       The recorder waits and tries again. A list is
#   that cannot be right             refused when it names no GKG zip with a size and
#                                    a hash, or a batch more than 2 hours after the
#                                    clock of this computer.
#   HTTP 404 for a batch of the      GDELT's list can name a batch before GDELT has
#   last 6 hours                     the file. The recorder waits and tries again.
#   HTTP 404 for an older batch      GDELT does not have the batch. After 2 cycles
#   that GDELT's list has moved      in a row the recorder gives up on the batch.
#   past
#   HTTP 404 for an older batch      After 8 cycles the recorder gives up on the batch.
#   that is the newest of GDELT's
#   list, HTTP 410, a bad zip, a
#   wrong hash, a zip with no rows
#   a disk that is nearly full,      The recorder halts: a person has to fix the
#   a changed GKG format             cause (see GdeltRecorderHalt in Storage.jl).
#
# A batch that the recorder gives up on is written to state/missing_batches.txt.
#
# The files of the data folder are described in Storage.jl, the filters in
# Filter.jl, and the heartbeat in Watchdog.jl.
# =============================================================================

# --- TYPES BELOW HERE ----------------------------------------------------------------------------------------- #
"""
    struct GdeltRecorderSettings

The settings of the recorder, as the recorder reads them from `config/settings.toml`.

### Fields
- `data_dir::String`: the data folder, as an absolute path. A relative `data_dir` of the settings file starts at the root folder of the recorder. The default is `data`.
- `poll_seconds::Float64`: how long the recorder waits after a cycle that worked, in seconds, `1` or more. The default is `60`.
- `max_catchup_batches::Int`: after a long stop, the recorder fetches at most this many missed batches, the newest ones, and writes the older batches to `state/missing_batches.txt`. The default of `672` covers seven days when all batches fall on quarter-hour slots.
- `warn_free_gb::Float64`: the recorder logs a warning when the disk of the data folder has less free space than this, in GB. The default is `10`.
- `stop_free_gb::Float64`: the recorder halts when the disk of the data folder has less free space than this, in GB, so that the disk does not fill up. The default is `2`.
"""
struct GdeltRecorderSettings
    data_dir::String
    poll_seconds::Float64
    max_catchup_batches::Int
    warn_free_gb::Float64
    stop_free_gb::Float64
end

"""
    mutable struct GdeltRecorder

A recorder of GDELT GKG batches. Make a recorder with [`connect_recorder`](@ref),
run the recorder with [`record!`](@ref) or [`record_once!`](@ref), and stop a
running recorder with [`stop!`](@ref).

### Fields
What the recorder was made from:
- `client::GdeltClient`: the client that makes the requests to GDELT.
- `root::String`: the root folder, which holds `config/settings.toml` and `config/filters.toml`.
- `settings::GdeltRecorderSettings`: the settings.
- `filters::GdeltFilters`: the filters.

The progress of the current run, which [`record!`](@ref) resets when a run starts:
- `latest_available::Union{Nothing,String}`: the newest batch that GDELT lists.
- `last_done::Union{Nothing,String}`: the checkpoint, the newest batch that is finished.
- `batches_saved::Int`: the batches that were saved.
- `batches_repeat::Int`: the batches that were already complete on disk.
- `batches_given_up::Int`: the batches that were written to `state/missing_batches.txt`.
- `rows_total::Int`, `rows_matched::Int`, `rows_malformed::Int`: the rows of the saved batches, the rows that matched the filters, and the rows with the wrong number of columns.
- `cycles::Int`: the cycles of the run.
- `failures::Int`: the cycles in a row that failed.
- `state::String`: the state of the last heartbeat, e.g. `"waiting"`.
- `started_at::DateTime`, `started_unix::Float64`: when the run started, in UTC, and in seconds since 1970.
- `last_batch_unix::Float64`: when the checkpoint last moved.
- `last_saved_unix::Float64`: when a batch was last saved or found complete. A batch that the recorder gave up on does not move this time.
- `last_cycle_ok_unix::Union{Nothing,Float64}`: when a cycle last worked.
- `not_found::Dict{String,Int}`: for a pending batch, the cycles in a row in which GDELT answered HTTP `404`.
- `problems::Dict{String,Int}`: for a pending batch, the cycles in which the download was bad.
- `expected::Dict{String,Tuple{Int,String}}`: for a pending batch that GDELT's list named, the size and the MD5 hash of the list.

The state of the run:
- `running::Bool`: `true` while `record!` or `record_once!` runs.
- `stop_requested::Bool`: `true` after [`stop!`](@ref), until the run that the stop ends is over.
- `warned_checkpoint::Bool`: whether this run has logged that the checkpoint is later than GDELT's newest batch.
- `exit_hook_set::Bool`: whether [`record!`](@ref) has registered the function that ends a run when the Julia process exits.
- `exiting::Bool`: `true` once that function has ended a run. The Julia process is on its way out, and the recorder writes nothing more.
- `exit_process::Bool`: whether that function also ends the Julia process. A run has the value of the `exit_process` argument of [`record!`](@ref), and the value is `false` when no run goes on.
- `lock::Union{Nothing,_RecorderLock}`: the data folder lock held during a run.
- `beat_timer::Union{Nothing,Timer}`: the timer of the heartbeat, which fires every `heartbeat_seconds` while a run goes on.
- `beat_task::Union{Nothing,Task}`: the task that rewrites the heartbeat each time the timer fires.
- `beat_lock::ReentrantLock`: held while the heartbeat is written.

What a test replaces, so that the test neither waits nor depends on the time or the disk:
- `heartbeat_seconds::Float64`: the time between two heartbeats. The default is `15`.
- `wait_step_seconds::Float64`: the longest single call of `pause`. The default is `1`, so a recorder that waits notices `stop!` within a second.
- `pause::Function`: called with a number of seconds, to wait. The default is `sleep`.
- `clock::Function`: called with no argument, returns the time in UTC as a `DateTime`. The default is the clock of the computer.
- `free_space::Function`: called with a path, returns the free space of the disk of that path, in bytes.
"""
mutable struct GdeltRecorder

    # what the recorder was made from -
    client::GdeltClient
    root::String
    settings::GdeltRecorderSettings
    filters::GdeltFilters

    # the progress of the current run -
    latest_available::Union{Nothing,String}
    last_done::Union{Nothing,String}
    batches_saved::Int
    batches_repeat::Int
    batches_given_up::Int
    rows_total::Int
    rows_matched::Int
    rows_malformed::Int
    cycles::Int
    failures::Int
    state::String
    started_at::DateTime
    started_unix::Float64
    last_batch_unix::Float64
    last_saved_unix::Float64
    last_cycle_ok_unix::Union{Nothing,Float64}
    not_found::Dict{String,Int}
    problems::Dict{String,Int}
    expected::Dict{String,Tuple{Int,String}}

    # the state of the run -
    running::Bool
    stop_requested::Bool
    warned_checkpoint::Bool
    exit_hook_set::Bool
    exiting::Bool
    exit_process::Bool
    lock::Union{Nothing,_RecorderLock}
    beat_timer::Union{Nothing,Timer}
    beat_task::Union{Nothing,Task}
    beat_lock::ReentrantLock

    # what a test replaces -
    heartbeat_seconds::Float64
    wait_step_seconds::Float64
    pause::Function
    clock::Function
    free_space::Function

    """
        GdeltRecorder(client::GdeltClient, root::String, settings::GdeltRecorderSettings, filters::GdeltFilters)

    A recorder that has not run yet. Call [`connect_recorder`](@ref), which
    reads the settings and the filters, in place of this constructor.
    """
    function GdeltRecorder(client::GdeltClient, root::String, settings::GdeltRecorderSettings,
        filters::GdeltFilters)

        return new(client, root, settings, filters,
            nothing, nothing, 0, 0, 0, 0, 0, 0, 0, 0, "new", now(UTC), time(), time(), time(), nothing,
            Dict{String,Int}(), Dict{String,Int}(), Dict{String,Tuple{Int,String}}(),
            false, false, false, false, false, false, nothing, nothing, nothing, ReentrantLock(),
            _HEARTBEAT_SECONDS, _WAIT_STEP_SECONDS, sleep, _utc_now, _free_bytes);
    end
end

"""
    Base.show(io::IO, recorder::GdeltRecorder)

Print the data folder, the version of the filters, and whether the recorder runs.
"""
function Base.show(io::IO, recorder::GdeltRecorder)
    print(io, "GdeltRecorder(data_dir = $(repr(recorder.settings.data_dir)), " *
        "filter_version = $(repr(recorder.filters.version)), running = $(recorder.running))");
end
# --- TYPES ABOVE HERE ----------------------------------------------------------------------------------------- #

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# GDELT publishes a batch every 15 minutes -
const _SLOT = Millisecond(Minute(15));

# the time between two heartbeats, and the longest single wait, in seconds -
const _HEARTBEAT_SECONDS = 15.0;
const _WAIT_STEP_SECONDS = 1.0;

# after a cycle that failed, the wait doubles from the first value up to the second, in seconds -
const _FIRST_RETRY_SECONDS = 30.0;
const _LONGEST_RETRY_SECONDS = 300.0;

# the cycles after which the recorder gives up on a batch: for a bad download,
# and, in a row, for an older batch that GDELT does not have (HTTP 404) -
const _MAX_PROBLEM_CYCLES = 8;
const _MAX_NOT_FOUND_CYCLES = 2;

# GDELT's list can name a batch before GDELT has the file. For this long after
# the time of a batch, HTTP 404 means that the batch is late, in seconds -
const _LATE_BATCH_SECONDS = 6 * 3600.0;

# The time in the name of a batch can be after the clock of the computer that
# downloads the batch: on 2026-11-28 a batch named 21:45:00 UTC was downloaded
# at 21:34:31 UTC. A list that names a batch more than this long after the clock
# of the recorder cannot be right, in seconds -
const _LIST_AHEAD_SECONDS = 2 * 3600.0;

# an MD5 hash as GDELT's list writes it: 32 hexadecimal digits -
const _MD5_TEXT = r"^[0-9a-fA-F]{32}$";

# the keys of config/settings.toml -
const _SETTINGS_KEYS = ["data_dir", "poll_seconds", "max_catchup_batches", "warn_free_gb", "stop_free_gb"];

# === THE CLOCK, THE DISK, AND THE SETTINGS BELOW HERE ======================== #
"""
    _utc_now() -> DateTime

The time of the computer's clock, in UTC.
"""
function _utc_now()::DateTime
    return now(UTC);
end

"""
    _free_bytes(path::AbstractString) -> Float64

The free space of the disk that holds `path`, in bytes.
"""
function _free_bytes(path::AbstractString)::Float64
    return Float64(Base.Filesystem.diskstat(path).available);
end

"""
    _default_data_dir(root::AbstractString) -> String

The data folder of a root folder whose settings do not name one: `data` under `root`.
"""
function _default_data_dir(root::AbstractString)::String
    return joinpath(root, "data");
end

"""
    _settings_data_dir(root::AbstractString) -> String

The data folder of the root folder `root`: the `data_dir` of
`config/settings.toml` under `root`, or `data` under `root` when `root` has no
settings file or the settings file holds no `data_dir`. A relative `data_dir`
starts at `root`.

Only the key `data_dir` is read, so the function also gives the data folder of
a settings file whose other keys cannot be used. The recorder writes the
heartbeat of a halt for such a file to this data folder, and the script
`scripts/watchdog.jl` reads the heartbeat of this data folder. Both call this
function, so that the watchdog reads where the recorder writes.

### Throws
- `ArgumentError`: when the settings file is not TOML, or its `data_dir` is not the path of a folder. The message names the settings file.
"""
function _settings_data_dir(root::AbstractString)::String

    path = joinpath(root, "config", "settings.toml");
    if (isfile(path) == false)
        return _default_data_dir(root);
    end

    settings = TOML.tryparsefile(path);
    if (isa(settings, TOML.ParserError) == true)
        throw(ArgumentError("The settings file $(path) is not valid TOML. " * sprint(showerror, settings)));
    end

    folder = get(settings, "data_dir", "data");
    if (isa(folder, AbstractString) == false || isempty(strip(folder)) == true)
        throw(ArgumentError("The settings file $(path) holds $(repr(folder)) under data_dir, " *
            "and data_dir must be the path of a folder."));
    end

    return abspath(root, folder);
end

"""
    _halt_data_dir(root::AbstractString) -> String

Where the heartbeat of a halt goes when the settings file of `root` cannot be
used: the data folder that the settings file names, or `data` under `root`
when no data folder can be read from the settings file.
"""
function _halt_data_dir(root::AbstractString)::String

    try
        return _settings_data_dir(root);
    catch exception
        if (isa(exception, ArgumentError) == false)
            rethrow();
        end
    end

    return _default_data_dir(root);
end

"""
    _settings_number(config::AbstractDict, key::String, default::Float64, path::AbstractString) -> Float64

The number under `key` in the settings file `path`, or `default` when the file
does not hold `key`.

### Throws
- `GdeltRecorderHalt`: when the value is not a number, or is not finite (`nan` or `inf`).
"""
function _settings_number(config::AbstractDict, key::String, default::Float64, path::AbstractString)::Float64

    if (haskey(config, key) == false)
        return default;
    end

    value = config[key];
    if (isa(value, Real) == false || isa(value, Bool) == true || isfinite(value) == false)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `$(key)` holds " *
            "$(repr(value)), and must be a finite number."));
    end

    return Float64(value);
end

"""
    _load_settings(path::AbstractString, root::AbstractString) -> GdeltRecorderSettings

Read the settings file `path`. Every key is optional, and a key that the file
does not hold gets the default that [`GdeltRecorderSettings`](@ref) lists.

A value that would switch a safeguard off halts the recorder: a `poll_seconds`
below `1`, which makes the recorder ask GDELT without a pause, and a
`warn_free_gb` or `stop_free_gb` that is negative or not a finite number,
which no amount of free space is ever below. A key that is not a setting halts
too, because a misspelled key would leave its setting at the default without a
word. A `max_catchup_batches` below `1` becomes `1`.

### Arguments
- `path::AbstractString`: the path of the settings file, a TOML file.
- `root::AbstractString`: the root folder, where a relative `data_dir` starts.

### Throws
- `GdeltRecorderHalt`: when the file is missing or is not TOML, or holds a value that this function refuses. The reason names `path` and the key.
"""
function _load_settings(path::AbstractString, root::AbstractString)::GdeltRecorderSettings

    if (isfile(path) == false)
        throw(GdeltRecorderHalt("The settings file $(path) was not found."));
    end

    config = TOML.tryparsefile(path);
    if (isa(config, TOML.ParserError) == true)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the file is not valid TOML. " *
            sprint(showerror, config)));
    end

    # a key that is not a setting is most often a setting that was misspelled -
    for key ∈ keys(config)
        if (in(key, _SETTINGS_KEYS) == false)
            throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the file holds the key " *
                "`$(key)`, which is not a setting. The settings are $(join(_SETTINGS_KEYS, ", "))."));
        end
    end

    # the data folder -
    data_dir = get(config, "data_dir", "data");
    if (isa(data_dir, AbstractString) == false || isempty(strip(data_dir)) == true)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `data_dir` holds " *
            "$(repr(data_dir)), and must be the path of a folder."));
    end

    # how long to wait between two cycles -
    poll_seconds = _settings_number(config, "poll_seconds", 60.0, path);
    if (poll_seconds < 1.0)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `poll_seconds` is " *
            "$(poll_seconds), and must be 1 or more."));
    end

    # the catch-up limit -
    max_catchup_batches = get(config, "max_catchup_batches", 672);
    if (isa(max_catchup_batches, Integer) == false || isa(max_catchup_batches, Bool) == true)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `max_catchup_batches` " *
            "holds $(repr(max_catchup_batches)), and must be a whole number."));
    end

    # the two disk limits -
    warn_free_gb = _settings_number(config, "warn_free_gb", 10.0, path);
    if (warn_free_gb < 0.0)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `warn_free_gb` is " *
            "$(warn_free_gb), and must not be negative."));
    end
    stop_free_gb = _settings_number(config, "stop_free_gb", 2.0, path);
    if (stop_free_gb < 0.0)
        throw(GdeltRecorderHalt("The settings file $(path) cannot be used: the key `stop_free_gb` is " *
            "$(stop_free_gb), and must not be negative."));
    end

    return GdeltRecorderSettings(abspath(root, data_dir), poll_seconds, max(1, Int(max_catchup_batches)),
        warn_free_gb, stop_free_gb);
end

"""
    _halt_before_start!(data_dir::AbstractString, reason::AbstractString) -> Union{}

Halt a recorder that could not be made, and leave the halt where the watchdog
finds it: the `halted` heartbeat is written to `data_dir`. Without this
heartbeat, the watchdog would go on reading the heartbeat of an earlier run,
which may say `finished`.

The heartbeat is not written when a recorder that runs holds `data_dir`,
because the heartbeat belongs to that recorder.

### Returns
- `Union{}`: nothing, because the function always throws.

### Throws
- `GdeltRecorderHalt`: always, with `reason`.
"""
function _halt_before_start!(data_dir::AbstractString, reason::AbstractString)::Union{}

    try
        owner = _claim_lock!(data_dir);
        try
            _write_heartbeat!(data_dir, Dict{String,Any}("state" => "halted", "reason" => _halt_message(reason)));
        finally
            _release_lock!(owner);
        end
    catch exception
        if (isa(exception, Base.IOError) == true || isa(exception, SystemError) == true)
            println("Could not write the halt heartbeat: ", sprint(showerror, exception));
        elseif (isa(exception, GdeltRecorderHalt) == false || exception.retry == false)
            rethrow();
        end
    end

    throw(GdeltRecorderHalt(String(reason)));
end

"""
    _check_space(recorder::GdeltRecorder; warn::Bool) -> Nothing

Compare the free space of the disk of the data folder with the two limits of
the settings. With `warn = true`, free space under `warn_free_gb` is a warning
in the log. The recorder never deletes saved data to make room.

### Throws
- `GdeltRecorderHalt`: when the free space is under `stop_free_gb`.
"""
function _check_space(recorder::GdeltRecorder; warn::Bool)::Nothing

    settings = recorder.settings;
    free_gb = recorder.free_space(settings.data_dir) / 1e9;

    if (free_gb < settings.stop_free_gb)
        throw(GdeltRecorderHalt("Only $(round(free_gb; digits = 2)) GB free on the disk of " *
            "$(settings.data_dir), which is under the stop_free_gb of $(settings.stop_free_gb) GB in " *
            "config/settings.toml. The recorder stops so that the disk does not fill up. Make room on the disk"));
    end

    if (warn == true && free_gb < settings.warn_free_gb)
        _log_line(settings.data_dir, "WARN", "Disk space is low: $(round(free_gb; digits = 2)) GB free");
    end

    return nothing;
end

# === THE PENDING BATCHES BELOW HERE ========================================== #
"""
    _pending_grid(last_done::AbstractString, latest::AbstractString) -> Tuple{DateTime,Int,Bool}

Where the pending batches are: the batches after the checkpoint `last_done`, up
to the newest batch that GDELT lists, `latest`.

Count each quarter-hour slot after the checkpoint up to the latest batch.
If the latest batch falls between slots, the caller adds it after the final
slot. Previously listed batches between slots are counted separately.

### Returns
- `Tuple{DateTime,Int,Bool}`: the time of the first pending slot of the grid, the number of pending slots of the grid, and whether the newest batch is pending and off the grid.
"""
function _pending_grid(last_done::AbstractString, latest::AbstractString)::Tuple{DateTime,Int,Bool}

    start = _batch_time(last_done);
    stop = _batch_time(latest);

    # the first slot of the grid after the checkpoint -
    first_slot = floor(start, Minute(15)) + Minute(15);
    if (stop <= start)
        return (first_slot, 0, false);
    end

    # the slots of the grid, by arithmetic: no name is built here -
    last_slot = floor(stop, Minute(15));
    slots = 0;
    if (first_slot <= last_slot)
        slots = div(last_slot - first_slot, _SLOT) + 1;
    end

    return (first_slot, slots, stop != last_slot);
end

"""
    _slot_before(name::AbstractString) -> String

Return the quarter-hour filename immediately before `name`. The recorder
uses this slot as its initial checkpoint so its first observed batch is pending.
"""
function _slot_before(name::AbstractString)::String
    return _batch_name(floor(_batch_time(name) - Millisecond(1), Minute(15)));
end

"""
    _pending_batch_count(last_done::AbstractString, latest::AbstractString) -> Int

Count the quarter-hour slots and the latest batch using `_pending_grid`.
"""
function _pending_batch_count(last_done::AbstractString, latest::AbstractString)::Int

    _, slots, off_grid = _pending_grid(last_done, latest);
    if (off_grid == true)
        return slots + 1;
    end

    return slots;
end

"""
    _pending_batch_at(last_done::AbstractString, latest::AbstractString, index::Int) -> String

Return the filename at position `index` among the quarter-hour slots and
the latest batch, starting at `1` for the oldest.
"""
function _pending_batch_at(last_done::AbstractString, latest::AbstractString, index::Int)::String

    first_slot, slots, _ = _pending_grid(last_done, latest);
    if (index <= slots)
        return _batch_name(first_slot + _SLOT * (index - 1));
    end

    return String(latest);
end

"""
    _earlier_off_grid(recorder::GdeltRecorder) -> Vector{String}

Names between the checkpoint and the current listing that the quarter-hour
schedule omits. The scheduling functions already include the latest filename.
"""
function _earlier_off_grid(recorder::GdeltRecorder)::Vector{String}

    names = String[];
    for name ∈ keys(recorder.expected)
        if (recorder.last_done < name < recorder.latest_available && _off_grid(name) == true)
            push!(names, name);
        end
    end
    return names;
end

"""
    _pending_batches(last_done, latest, limit, earlier_off_grid = String[]) -> Vector{String}

The file names of the pending batches, oldest first: at most `limit` names, the
newest ones. Merge the listed off-grid names with the newest `limit` scheduled
batches. Older quarter-hour slots are counted without generating their names.
"""
function _pending_batches(last_done::AbstractString, latest::AbstractString, limit::Int,
    earlier_off_grid::Vector{String} = String[])::Vector{String}

    total = _pending_batch_count(last_done, latest);

    names = String[];
    for index ∈ max(1, total - limit + 1):total
        push!(names, _pending_batch_at(last_done, latest, index));
    end
    if (isempty(earlier_off_grid) == false)
        append!(names, earlier_off_grid);
        sort!(names);
        deleteat!(names, 1:max(0, length(names) - limit));
    end

    return names;
end

# === THE HEARTBEAT OF A RUN BELOW HERE ======================================= #
"""
    _heartbeat_fields(recorder::GdeltRecorder, state::String, reason::Union{Nothing,String}) -> Dict{String,Any}

What the heartbeat says about the recorder as the recorder is now: the state
`state`, the progress of the run, and the counters. A `reason` is given with
the states `halted` and `crashed`. Watchdog.jl lists the states.
"""
function _heartbeat_fields(recorder::GdeltRecorder, state::String,
    reason::Union{Nothing,String})::Dict{String,Any}

    # the free space is a courtesy: a disk that cannot be read must not stop
    # the heartbeat. An interrupt is not about the disk, and is passed on -
    free_gb = nothing;
    try
        free_gb = round(recorder.free_space(recorder.settings.data_dir) / 1e9; digits = 1);
    catch exception
        if (isa(exception, InterruptException) == true)
            rethrow();
        end
        free_gb = nothing;
    end

    # how many batches the recorder is behind GDELT -
    behind = nothing;
    if (isnothing(recorder.latest_available) == false && isnothing(recorder.last_done) == false)
        behind = _pending_batch_count(recorder.last_done, recorder.latest_available) + length(_earlier_off_grid(recorder));
    end

    return Dict{String,Any}(
        "state" => state,
        "reason" => reason,
        "started" => _utc_text(recorder.started_at),
        "uptime_seconds" => round(time() - recorder.started_unix; digits = 1),
        "filter_version" => recorder.filters.version,
        "latest_available" => recorder.latest_available,
        "latest_done" => recorder.last_done,
        "behind_batches" => behind,
        "last_batch_unix" => recorder.last_batch_unix,
        "last_saved_unix" => recorder.last_saved_unix,
        "last_cycle_ok_unix" => recorder.last_cycle_ok_unix,
        "failures" => recorder.failures,
        "free_gb" => free_gb,
        "counters" => Dict{String,Any}(
            "cycles" => recorder.cycles,
            "batches_saved" => recorder.batches_saved,
            "batches_repeat" => recorder.batches_repeat,
            "batches_given_up" => recorder.batches_given_up,
            "rows_total" => recorder.rows_total,
            "rows_matched" => recorder.rows_matched,
            "rows_malformed" => recorder.rows_malformed));
end

"""
    _publish_heartbeat!(recorder::GdeltRecorder, state::String; reason::Union{Nothing,String} = nothing) -> Nothing

Set the state of the recorder to `state`, and write the heartbeat. The record
loop and the heartbeat task both call this function, one at a time: the
function holds `recorder.beat_lock` while it works.

The function does nothing once the Julia process is exiting: `_stop_at_exit!`
has written the last heartbeat.
"""
function _publish_heartbeat!(recorder::GdeltRecorder, state::String;
    reason::Union{Nothing,String} = nothing)::Nothing

    if (recorder.exiting == true)
        return nothing;
    end

    lock(recorder.beat_lock);
    try

        # taking the lock can wait, and the exit function can run during that wait -
        if (recorder.exiting == true)
            return nothing;
        end
        recorder.state = state;
        _write_heartbeat!(recorder.settings.data_dir, _heartbeat_fields(recorder, state, reason));
    finally
        unlock(recorder.beat_lock);
    end

    return nothing;
end

"""
    _beat_loop(recorder::GdeltRecorder, timer::Timer) -> Nothing

Rewrite the heartbeat each time `timer` fires, until `timer` is closed. The
[`record!`](@ref) method starts this function as a task of its own, so that the
heartbeat stays fresh while the record loop waits for a long download. Without
this task, a download of a few minutes makes the watchdog report a recorder
that works as dead.

In the REPL, Control+C reaches Julia as an `InterruptException` in whichever
task waited last, and this task waits every time the timer is quiet. An
interrupt that arrives here is passed on as a request to stop, the same
request that [`stop!`](@ref) makes, and the task goes on until the run has ended.
"""
function _beat_loop(recorder::GdeltRecorder, timer::Timer)::Nothing

    while (true)
        try
            wait(timer);

            # the record loop may be in the middle of writing a heartbeat. Wait for
            # the lock, and only then read the state and whether the run goes on:
            # a state that was read before the wait would be written over the newer
            # heartbeat of the record loop, also over the last heartbeat of the run -
            lock(recorder.beat_lock);
            try
                if (recorder.running == true)
                    _publish_heartbeat!(recorder, recorder.state);
                end
            finally
                unlock(recorder.beat_lock);
            end
        catch exception

            # Control+C: ask the record loop to stop, and keep the heartbeat going -
            if (isa(exception, InterruptException) == true)
                recorder.stop_requested = true;
                continue;
            end

            # a closed timer: the run has ended -
            if (isa(exception, EOFError) == true)
                return nothing;
            end
            rethrow();
        end
    end
end

"""
    _previous_last_saved(data_dir::AbstractString) -> Union{Nothing,Float64}

The `last_saved_unix` of the heartbeat that an earlier run left in `data_dir`,
or `nothing` when the data folder has no heartbeat with that time. A new run
starts from this time, so that a restart does not hide from the watchdog how
long ago a batch was last saved.
"""
function _previous_last_saved(data_dir::AbstractString)::Union{Nothing,Float64}

    path = _heartbeat_path(data_dir);
    if (isfile(path) == false)
        return nothing;
    end

    beat = TOML.tryparsefile(path);
    if (isa(beat, TOML.ParserError) == true)
        return nothing;
    end

    value = get(beat, "last_saved_unix", nothing);
    if (isa(value, Real) == false || isa(value, Bool) == true)
        return nothing;
    end

    return Float64(value);
end

# === ONE BATCH BELOW HERE ==================================================== #
"""
    _latest_gkg(recorder::GdeltRecorder) -> NamedTuple

Read GDELT's list of the newest files, and return the English GKG zip of the
list: its file name (`name`), its size in bytes (`size`), and its MD5 hash
(`md5`). The address that the list gives is not used: the recorder requests a
zip from the data host of its client.

The recorder moves its checkpoint up to the batch of the list, so a list that
cannot be right is refused. A line of the list is used only when its size is
above `0` and its hash is 32 hexadecimal digits. A batch whose time is more
than 2 hours after the clock of the recorder is refused, because the recorder
would otherwise write the batches up to that time down as missing, or ask for
them until that time comes.

### Throws
- `GdeltError`: when the request for the list fails.
- `_GdeltBatchProblem`: when the list names no English GKG zip with such a size and such a hash, or names a batch more than 2 hours after the clock of the recorder.
"""
function _latest_gkg(recorder::GdeltRecorder)::NamedTuple

    table = api(recorder.client, build(MyGdeltLatestFilesEndpointModel));

    for index ∈ 1:size(table, 1)

        name = table[index, "name"];
        bytes = table[index, "size"];
        hash = table[index, "md5"];
        batch_time = _batch_time(name);
        if (isnothing(batch_time) == true || ismissing(bytes) == true || ismissing(hash) == true)
            continue;
        end
        if (bytes <= 0 || occursin(_MD5_TEXT, hash) == false)
            continue;
        end

        ahead_seconds = div(batch_time - recorder.clock(), Millisecond(1)) / 1000.0;
        if (ahead_seconds > _LIST_AHEAD_SECONDS)
            throw(_GdeltBatchProblem("lastupdate.txt", "GDELT's list of the newest files names the batch $(name), " *
                "whose time is more than 2 hours after the clock of this computer, " *
                "$(_utc_text(recorder.clock())). Check the clock of this computer"));
        end

        return (name = String(name), size = Int(bytes), md5 = String(hash));
    end

    throw(_GdeltBatchProblem("lastupdate.txt", "GDELT's list of the newest files names no English GKG zip " *
        "with a size above 0 and an MD5 hash of 32 hexadecimal digits"));
end

"""
    _matches_list(name::AbstractString, zipbytes::Vector{UInt8}, expected::Tuple{Int,String}) -> Bool

Whether `zipbytes` has the size and the MD5 hash that GDELT's list gave for the batch `name`.
"""
function _matches_list(name::AbstractString, zipbytes::Vector{UInt8}, expected::Tuple{Int,String})::Bool

    try
        _verify_download(name, zipbytes, expected[1], expected[2]);
    catch exception
        if (isa(exception, _GdeltBatchProblem) == true)
            return false;
        end
        rethrow();
    end

    return true;
end

"""
    _fetch_batch(recorder::GdeltRecorder, name::AbstractString) -> Tuple{Vector{UInt8},Bool,DateTime}

Get the zip of the batch `name`: from the backup of the data folder when a good
backup is there, and from GDELT otherwise.

The size and the hash of GDELT's list are known for a batch that the list
named while the batch was pending. Such a batch is checked against the list,
also when the list has moved on to a newer batch, and also when the bytes come
from the backup. A listed off-grid batch retains its size and hash across a
restart. A batch with no inventory entry is checked by the CRC of its zip.

### Returns
- `Tuple{Vector{UInt8},Bool,DateTime}`: the bytes of the zip, whether the bytes were checked against GDELT's list, and when the zip was downloaded, in UTC.

### Throws
- `GdeltError`: when the request fails.
- `_GdeltBatchProblem`: when the download differs from GDELT's list.
"""
function _fetch_batch(recorder::GdeltRecorder, name::AbstractString)::Tuple{Vector{UInt8},Bool,DateTime}

    data_dir = recorder.settings.data_dir;
    expected = get(recorder.expected, name, nothing);

    # a good backup saves the request. A recorder that was stopped between two
    # writes leaves such a backup, and GDELT may no longer have the zip -
    zipbytes = _read_backup(data_dir, name);
    if (isnothing(zipbytes) == false)
        downloaded_at = unix2datetime(mtime(_backup_path(data_dir, name)));
        if (isnothing(expected) == true)
            return (zipbytes, false, downloaded_at);
        end
        if (_matches_list(name, zipbytes, expected) == true)
            return (zipbytes, true, downloaded_at);
        end
    end

    # the zip, from the data host of the client -
    stamp = String(SubString(name, 1, 14));
    request_url = url(recorder.client, build(MyGdeltGkgFileEndpointModel, (stamp = stamp,)));
    zipbytes = _http_get(recorder.client, request_url);
    downloaded_at = recorder.clock();

    if (isnothing(expected) == true)
        return (zipbytes, false, downloaded_at);
    end

    _verify_download(name, zipbytes, expected[1], expected[2]);
    return (zipbytes, true, downloaded_at);
end

"""
    _finish_batch!(recorder::GdeltRecorder, name::AbstractString) -> Nothing

Move the checkpoint to the batch `name`, which was saved, was found complete,
or was given up on, and forget what the recorder kept about the batch.
"""
function _finish_batch!(recorder::GdeltRecorder, name::AbstractString)::Nothing

    _save_checkpoint!(recorder.settings.data_dir, name);
    recorder.last_done = String(name);
    recorder.last_batch_unix = time();

    # a catch-up skip can retire several pending entries at once -
    removed_off_grid = false;
    for known ∈ keys(recorder.expected)
        if (known <= name)
            removed_off_grid |= _off_grid(known);
            delete!(recorder.expected, known);
        end
    end
    for counters ∈ (recorder.not_found, recorder.problems)
        for batch ∈ keys(counters)
            if (batch <= name)
                delete!(counters, batch);
            end
        end
    end
    if (removed_off_grid == true)
        _save_off_grid!(recorder.settings.data_dir, recorder.expected);
    end

    return nothing;
end

"""
    _record_batch!(recorder::GdeltRecorder, name::AbstractString) -> Nothing

Record one pending batch, and move the checkpoint to the batch. A batch that is
complete on disk is counted and not downloaded again.

### Throws
- `GdeltError`, `_GdeltBatchProblem`, `_GdeltFormatChanged`: see `_fetch_batch` and `_store_batch!`. The checkpoint does not move.
"""
function _record_batch!(recorder::GdeltRecorder, name::AbstractString)::Nothing

    data_dir = recorder.settings.data_dir;

    # a recorder that was stopped after the description was written and before
    # the checkpoint moved leaves a complete batch -
    if (_is_complete(data_dir, recorder.filters, name) == true)
        recorder.batches_repeat += 1;
        recorder.last_saved_unix = time();
        _log_line(data_dir, "INFO", "Batch $(name) was already saved for these filters. Skipped.");
        _finish_batch!(recorder, name);
        return nothing;
    end

    zipbytes, verified, downloaded_at = _fetch_batch(recorder, name);

    # the exit function ran while the download was on its way: the run has
    # ended, the last heartbeat is written, and nothing more is saved -
    if (recorder.exiting == true)
        _wait_for_exit();
    end

    result = _store_batch!(zipbytes, name, recorder.filters, data_dir;
        downloaded_at = downloaded_at, md5_verified = verified);

    recorder.batches_saved += 1;
    recorder.rows_total += result.total;
    recorder.rows_matched += result.matched;
    recorder.rows_malformed += result.malformed;
    recorder.last_saved_unix = time();

    note = "";
    if (verified == false)
        note = " (not checked against GDELT's list)";
    end
    _log_line(data_dir, "INFO", "Batch $(name) saved: rows=$(result.total) matched=$(result.matched) " *
        "malformed=$(result.malformed)$(note)");

    _finish_batch!(recorder, name);
    return nothing;
end

"""
    _give_up!(recorder::GdeltRecorder, name::AbstractString, reason::AbstractString) -> Nothing

Stop trying the batch `name`. The batch is missing from the saved data, and the
log, the heartbeat, and `state/missing_batches.txt` say so. The checkpoint
moves past the batch. The time of the last saved batch does not move.
"""
function _give_up!(recorder::GdeltRecorder, name::AbstractString, reason::AbstractString)::Nothing

    data_dir = recorder.settings.data_dir;

    _log_line(data_dir, "WARN", "Giving up on batch $(name): $(reason). The batch is missing from the saved data.");
    _note_missing!(data_dir, "$(name) $(reason)");
    recorder.batches_given_up += 1;
    _finish_batch!(recorder, name);

    return nothing;
end

"""
    _is_about_batch(exception) -> Bool

Whether the failure `exception` says something about the batch that was
requested: a download that is bad (a zip that cannot be read, a zip with no
rows, a size or a hash that differs from GDELT's list), or the HTTP status
`404` or `410`, with which GDELT says that it does not have the file.

Every other failed request says nothing about the batch: a request with no
answer, HTTP `429`, an HTTP status of `500` or above, and a status such as
`401`, `403`, or `407`, which a proxy or a network sign-in page on the way to
GDELT sends. Such a failure never counts toward giving up on a batch.
"""
function _is_about_batch(exception)::Bool

    if (isa(exception, _GdeltBatchProblem) == true)
        return true;
    end
    if (isa(exception, GdeltError) == false)
        return false;
    end

    return (exception.status == 404 || exception.status == 410);
end

"""
    _is_late(recorder::GdeltRecorder, name::AbstractString) -> Bool

Whether the time of the batch `name` is less than 6 hours before the clock of
the recorder. GDELT's list can name such a batch before GDELT has the file, so
HTTP `404` for the batch means that the batch is late, and not that GDELT does
not have the batch. A batch whose time is after the clock is late too.
"""
function _is_late(recorder::GdeltRecorder, name::AbstractString)::Bool

    batch_time = _batch_time(name);
    if (isnothing(batch_time) == true)
        return false;
    end
    age_seconds = div(recorder.clock() - batch_time, Millisecond(1)) / 1000.0;

    return (age_seconds < _LATE_BATCH_SECONDS);
end

"""
    _try_batch!(recorder::GdeltRecorder, name::AbstractString, newest::AbstractString) -> Nothing

Record the pending batch `name`, and keep the count of the failures of the batch.

HTTP `404` for a batch whose time is less than 6 hours before the clock of the
recorder counts against nothing. GDELT's list can name a batch before GDELT
has the file, so the batch is late, and the next cycle asks for the batch again.

Any other failure that is about the batch counts against the batch (see
`_is_about_batch`). HTTP `404` for a batch that is not the newest batch of
GDELT's list counts toward the limit of 2 cycles in a row: GDELT does not have
the batch. Any other failure about the batch counts toward the limit of 8
cycles. At its limit the recorder gives up on the batch, and this function
returns, so that the cycle goes on to the next batch. A failure that is not
about the batch, e.g. HTTP `503` or HTTP `403`, is not counted.

### Throws
- The exception of the failure, when the recorder has not given up on the batch. The cycle ends, and the next cycle starts again at this batch.
"""
function _try_batch!(recorder::GdeltRecorder, name::AbstractString, newest::AbstractString)::Nothing

    try
        _record_batch!(recorder, name);
    catch exception

        # GDELT lists the batch, and does not have the file yet: nothing is
        # counted, and the next cycle asks for the batch again -
        if (isa(exception, GdeltError) == true && exception.status == 404 && _is_late(recorder, name) == true)
            give_up_time = _batch_time(name) + Millisecond(round(Int, _LATE_BATCH_SECONDS * 1000));
            _log_line(recorder.settings.data_dir, "INFO", "Batch $(name) is not at GDELT yet (HTTP 404). " *
                "The recorder asks for the batch again until $(_utc_text(give_up_time)).");
            rethrow();
        end

        # the cycles with HTTP 404 count only in a row: any other failure starts the count again -
        if (isa(exception, GdeltError) == false || exception.status != 404)
            delete!(recorder.not_found, name);
        end

        # only a failure about the batch is counted -
        if (_is_about_batch(exception) == false)
            rethrow();
        end

        failures = 0;
        limit = _MAX_PROBLEM_CYCLES;
        if (isa(exception, GdeltError) == true && exception.status == 404 && name != newest)
            failures = get(recorder.not_found, name, 0) + 1;
            recorder.not_found[name] = failures;
            limit = _MAX_NOT_FOUND_CYCLES;
        else
            failures = get(recorder.problems, name, 0) + 1;
            recorder.problems[name] = failures;
        end

        if (failures >= limit)
            _give_up!(recorder, name, sprint(showerror, exception));
            return nothing;
        end

        _log_line(recorder.settings.data_dir, "INFO", "Batch $(name) has failed in $(failures) cycle(s) " *
            "(the recorder gives up on the batch after $(limit)).");
        rethrow();
    end

    return nothing;
end

# === ONE CYCLE AND ONE RUN BELOW HERE ======================================== #
"""
    _should_stop(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime}) -> Bool

Whether the run has to end: [`stop!`](@ref) was called, or the time of a timed run is up.
"""
function _should_stop(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime})::Bool

    if (recorder.stop_requested == true)
        return true;
    end

    if (isnothing(deadline) == true)
        return false;
    end

    return (recorder.clock() >= deadline);
end

"""
    _run_cycle!(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime}) -> Nothing

One check of GDELT: read the list of the newest files, and record every pending
batch, oldest first. A failure ends the cycle. The free space and the end of
the run are checked before each batch, so a long catch-up cannot fill the disk
or run far past the end of a timed run.

### Throws
- `GdeltError`, `_GdeltBatchProblem`: the cycle failed, and a later cycle may work.
- `_GdeltFormatChanged`, `GdeltRecorderHalt`: the recorder has to halt.
"""
function _run_cycle!(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime})::Nothing

    data_dir = recorder.settings.data_dir;
    limit = recorder.settings.max_catchup_batches;

    # the newest batch, and what GDELT's list says about its zip -
    listing = _latest_gkg(recorder);
    recorder.latest_available = listing.name;
    if (isnothing(recorder.last_done) == true || listing.name > recorder.last_done)
        entry = (listing.size, listing.md5);
        if (get(recorder.expected, listing.name, nothing) != entry)
            recorder.expected[listing.name] = entry;
            if (_off_grid(listing.name) == true)
                _save_off_grid!(data_dir, recorder.expected);
            end
        end
    end

    # start immediately before the first observed batch, including one retained from a prior run -
    if (isnothing(recorder.last_done) == true)
        first_pending = minimum(keys(recorder.expected));
        before = _slot_before(first_pending);
        _save_checkpoint!(data_dir, before);
        recorder.last_done = before;
        _log_line(data_dir, "INFO", "No checkpoint yet: starting with $(first_pending)");
    end

    earlier = _earlier_off_grid(recorder);
    total = _pending_batch_count(recorder.last_done, listing.name) + length(earlier);
    if (total == 0)

        # a checkpoint ahead of GDELT: nothing is pending until GDELT lists a later batch -
        if (_batch_time(recorder.last_done) > _batch_time(listing.name) && recorder.warned_checkpoint == false)
            recorder.warned_checkpoint = true;
            _log_line(data_dir, "WARN", "The checkpoint $(recorder.last_done) is later than the newest batch " *
                "that GDELT lists, $(listing.name). Nothing is recorded until GDELT lists a later batch. " *
                "If the checkpoint is wrong, stop the recorder and delete $(_checkpoint_path(data_dir))");
        end
        return nothing;
    end

    # include one extra name when a range is skipped, to identify its actual last batch -
    window = min(total, limit);
    if (total > limit)
        window += 1;
    end
    todo = _pending_batches(recorder.last_done, listing.name, window, earlier);
    if (total > limit)
        skipped = total - limit;
        first_skipped = _pending_batch_at(recorder.last_done, listing.name, 1);
        if (isempty(earlier) == false)
            first_skipped = min(first_skipped, minimum(earlier));
        end
        last_skipped = popfirst!(todo);
        text = "$(skipped) batches from $(first_skipped) to $(last_skipped) are too far back to catch up " *
            "(limit $(limit))";
        _log_line(data_dir, "WARN", text * ". They are missing from the saved data.");
        _note_missing!(data_dir, text);
        recorder.batches_given_up += skipped;
        _finish_batch!(recorder, last_skipped);
    end

    if (length(todo) > 1)
        _log_line(data_dir, "INFO", "Catching up: $(length(todo)) batches to fetch, up to $(last(todo))");
    end

    for name ∈ todo

        if (_should_stop(recorder, deadline) == true)
            return nothing;
        end
        _check_space(recorder; warn = false);

        _publish_heartbeat!(recorder, "working");
        _try_batch!(recorder, name, listing.name);
    end

    return nothing;
end

"""
    _cycle!(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime}) -> Float64

Run one cycle, write the heartbeat, and return how long to wait before the
next cycle, in seconds: `poll_seconds` after a cycle that worked, and a wait
that doubles from 30 seconds up to 5 minutes after cycles that failed.

### Throws
- `GdeltRecorderHalt`: when the format of the GKG file changed, or the disk is nearly full.
- Any exception that is not a failed request or a bad batch: the run crashes, and no batch is written down as missing for a defect of this code.
"""
function _cycle!(recorder::GdeltRecorder, deadline::Union{Nothing,DateTime})::Float64

    data_dir = recorder.settings.data_dir;

    try
        _run_cycle!(recorder, deadline);
    catch exception

        # the Julia process is exiting, and has closed the connection: this
        # failure says nothing about GDELT. The record! method takes it from here -
        if (recorder.exiting == true)
            rethrow();
        end

        if (isa(exception, _GdeltFormatChanged) == true)
            throw(GdeltRecorderHalt(sprint(showerror, exception)));
        end
        if (isa(exception, GdeltError) == false && isa(exception, _GdeltBatchProblem) == false)
            rethrow();
        end

        recorder.failures += 1;
        wait_seconds = min(_FIRST_RETRY_SECONDS * 2.0^min(recorder.failures - 1, 10), _LONGEST_RETRY_SECONDS);
        _log_line(data_dir, "WARN", sprint(showerror, exception));
        _log_line(data_dir, "INFO", "Trying again in $(wait_seconds) seconds");
        _publish_heartbeat!(recorder, "retrying");

        return wait_seconds;
    end

    recorder.failures = 0;
    recorder.last_cycle_ok_unix = time();

    removed = _prune_backups!(data_dir, recorder.filters; now_utc = recorder.clock());
    if (isempty(removed) == false)
        _log_line(data_dir, "INFO", "Removed $(length(removed)) old backup zip(s)");
    end

    _publish_heartbeat!(recorder, "waiting");
    return recorder.settings.poll_seconds;
end

"""
    _wait!(recorder::GdeltRecorder, seconds::Float64) -> Nothing

Wait `seconds` seconds, in steps of at most `recorder.wait_step_seconds`, and
return early when [`stop!`](@ref) is called.
"""
function _wait!(recorder::GdeltRecorder, seconds::Float64)::Nothing

    left = seconds;
    while (left > 0.0 && recorder.stop_requested == false)
        step = min(left, recorder.wait_step_seconds);
        recorder.pause(step);
        left -= step;
    end

    return nothing;
end

"""
    _save_filters_copy!(recorder::GdeltRecorder) -> Nothing

Keep the filter file of the version beside the matches of the version, as
`matches/<version>/filters.toml`. The bytes are the bytes that the version was
made from. A copy that exists is left alone.
"""
function _save_filters_copy!(recorder::GdeltRecorder)::Nothing

    path = joinpath(recorder.settings.data_dir, "matches", recorder.filters.version, "filters.toml");
    if (isfile(path) == false)
        _write_atomic(path, recorder.filters.source);
    end

    return nothing;
end

"""
    _report(recorder::GdeltRecorder) -> String

The counters of the run, as one line for the log.
"""
function _report(recorder::GdeltRecorder)::String
    return "cycles=$(recorder.cycles) batches_saved=$(recorder.batches_saved) " *
        "batches_repeat=$(recorder.batches_repeat) given_up=$(recorder.batches_given_up) " *
        "rows=$(recorder.rows_total) matched=$(recorder.rows_matched) " *
        "malformed=$(recorder.rows_malformed) last_batch=$(recorder.last_done)";
end

"""
    _start_run!(recorder::GdeltRecorder) -> Nothing

Reset run counters, copy the filter file, and check disk space. Restore the
checkpoint and pending off-grid entries before starting the log and heartbeat.

### Throws
- `GdeltRecorderHalt`: when the disk is nearly full or the checkpoint or pending batch file is damaged.
"""
function _start_run!(recorder::GdeltRecorder)::Nothing

    data_dir = recorder.settings.data_dir;

    # the progress of this run -
    recorder.latest_available = nothing;
    recorder.last_done = nothing;
    recorder.batches_saved = 0;
    recorder.batches_repeat = 0;
    recorder.batches_given_up = 0;
    recorder.rows_total = 0;
    recorder.rows_matched = 0;
    recorder.rows_malformed = 0;
    recorder.cycles = 0;
    recorder.failures = 0;
    recorder.state = "starting";
    recorder.started_at = now(UTC);
    recorder.started_unix = time();
    recorder.last_batch_unix = time();
    recorder.last_cycle_ok_unix = nothing;
    recorder.warned_checkpoint = false;
    empty!(recorder.not_found);
    empty!(recorder.problems);
    empty!(recorder.expected);

    # the watchdog measures "no batch for too long" from the last saved batch,
    # and a restart must not reset that time -
    recorder.last_saved_unix = time();
    previous = _previous_last_saved(data_dir);
    if (isnothing(previous) == false)
        recorder.last_saved_unix = previous;
    end

    _save_filters_copy!(recorder);
    _check_space(recorder; warn = false);
    recorder.last_done = _load_checkpoint(data_dir);
    _load_off_grid!(data_dir, recorder.expected, recorder.last_done);

    _log_line(data_dir, "INFO", "Recorder started. filter_version=$(recorder.filters.version)");
    if (isnothing(recorder.last_done) == false)
        _log_line(data_dir, "INFO", "Last finished batch: $(recorder.last_done)");
    end

    # a file of raw_zips/ that the pruning will never remove -
    odd = _odd_backup_names(data_dir);
    if (isempty(odd) == false)
        _log_line(data_dir, "WARN", "$(length(odd)) file(s) of raw_zips/ have a name whose 14 digits are not " *
            "a date and a time, e.g. $(first(odd)). The recorder never deletes such a file.");
    end

    _publish_heartbeat!(recorder, "starting");
    recorder.beat_timer = Timer(recorder.heartbeat_seconds; interval = recorder.heartbeat_seconds);
    recorder.beat_task = errormonitor(@async _beat_loop(recorder, recorder.beat_timer));

    return nothing;
end

"""
    _end_run!(recorder::GdeltRecorder, exception) -> Nothing

End a run: write the last line of the log and the last heartbeat. The state of
the last heartbeat says how the run ended:

- `finished`: a timed run reached its end (`exception` is `nothing`).
- `stopped`: [`stop!`](@ref) was called, or the run was interrupted by Control+C in the REPL.
- `halted`: `exception` is a [`GdeltRecorderHalt`](@ref).
- `crashed`: `exception` is any other exception.

The `running` field is set to `false` before the last heartbeat is written, and
the heartbeat task writes nothing for a recorder that does not run, so the last
heartbeat stays the last.
"""
function _end_run!(recorder::GdeltRecorder, exception)::Nothing

    data_dir = recorder.settings.data_dir;
    recorder.running = false;

    if (isnothing(exception) == true && recorder.stop_requested == false)
        _log_line(data_dir, "INFO", "Recorder finished. $(_report(recorder))");
        _publish_heartbeat!(recorder, "finished");
    elseif (isnothing(exception) == true || isa(exception, InterruptException) == true)
        _log_line(data_dir, "INFO", "Stopped. $(_report(recorder))");
        _publish_heartbeat!(recorder, "stopped");
    elseif (isa(exception, GdeltRecorderHalt) == true)
        message = _halt_message(exception.reason);
        _log_line(data_dir, "ERROR", message);
        _publish_heartbeat!(recorder, "halted"; reason = message);
    else
        message = "Crashed: " * first(sprint(showerror, exception, catch_backtrace()), 2000);
        _log_line(data_dir, "ERROR", message);
        _publish_heartbeat!(recorder, "crashed"; reason = message);
    end

    return nothing;
end

"""
    _stop_at_exit!(recorder::GdeltRecorder) -> Nothing

End the run of a recorder whose Julia process is exiting: write the heartbeat
of a stopped run, and the last line of the log. The [`record!`](@ref) method
registers this function with `atexit`.

This is how Control+C and `kill` end the run of `scripts/record.jl` as a
stopped run. Julia ends a script that receives the interrupt signal or the
terminate signal without an exception, so the code after the record loop never
runs, and Julia calls the `atexit` functions on the way out. Without this
function, the last heartbeat of such a recorder says `waiting`, and the
watchdog reports a recorder that was stopped on purpose as dead.

A script can ask Julia for an `InterruptException` in place of the exit, with
`Base.exit_on_sigint(false)`. The recorder does not rely on that exception:
Julia throws the exception into whichever task waited last, and when that task
has already finished, Julia ends with a fatal error.

**Nothing in this function may wait.** Julia runs an `atexit` function on top
of whichever task the signal interrupted. A wait hands the process back to the
other tasks, and the record loop goes on in the middle of the exit. So the
function writes the final heartbeat and log entry while the recorder still
owns its data folder. In library mode the process retains the guard until exit.

For a recorder whose run was started with `exit_process = true`, as
`scripts/record.jl` starts it, the function does not leave the end of the
process to Julia. After the heartbeat and the log line, the function removes
the PID file, releases the data folder, and ends the process with the exit code `0`, with the `_exit`
function of the C library. No other `atexit` function runs after that. The
reason is Julia 1.10, which can wait forever in its own exit after a signal:
the process can then keep the data folder locked.

The function must also need no compiling when Julia calls it, so
[`record!`](@ref) compiles the function when it registers the function. A
signal can stop Julia in the middle of compiling other code, and an exit
function that needs the compiler at that moment waits for it forever. Julia
itself can wait that way after this function has returned, when the signal
arrives while Julia compiles, which happens in the first seconds of a run. The
last heartbeat already says `stopped` then, and the process stays until it is
killed with `kill -9`. A run with `exit_process = true` does not get that far.

The function sets `recorder.exiting` before it writes, so that no other task
writes a heartbeat after the heartbeat of the stopped run. Julia then closes
every timer and every connection on its way out, and the tasks that wait for
them wake up with an error. The record loop wakes up that way too, sees
`recorder.exiting`, and calls `_wait_for_exit`, so that the error is not
recorded as a crash or as an outage of GDELT.

Does nothing for a recorder that does not run, which is the case on every exit
after [`record!`](@ref) has returned.
"""
function _stop_at_exit!(recorder::GdeltRecorder)::Nothing

    if (recorder.running == false)
        return nothing;
    end

    # the record loop and the heartbeat task write nothing from here on: the
    # heartbeat of this function is the last heartbeat, and the line that
    # follows the heartbeat is the last line of the log -
    recorder.exiting = true;
    recorder.running = false;
    recorder.stop_requested = true;
    recorder.state = "stopped";

    data_dir = recorder.settings.data_dir;
    _write_heartbeat!(data_dir, _heartbeat_fields(recorder, "stopped", nothing));
    _append_line(joinpath(data_dir, "logs", "recorder.log"),
        "$(_utc_text(now(UTC))) INFO Stopped: the Julia process is exiting. $(_report(recorder))");

    # a script whose only job is the recorder: give the data folder back, and
    # end the process here, with the exit code 0 -
    if (recorder.exit_process == true)
        try
            _release_lock!(recorder.lock);
        catch
        end
        ccall(:_exit, Cvoid, (Cint,), 0);
    end

    return nothing;
end

"""
    _wait_for_exit() -> Union{}

Stop the task that calls this function, for good. The record loop calls this
function when it wakes up in a Julia process that is exiting: the run has
ended, `_stop_at_exit!` has written the last heartbeat, and Julia ends the
process as soon as its own exit is done.

### Returns
- `Union{}`: nothing, because the function never returns.
"""
function _wait_for_exit()::Union{}

    # a condition that nothing ever notifies -
    while (true)
        wait(Condition());
    end
end

"""
    _problem_url(recorder::GdeltRecorder, problem::_GdeltBatchProblem) -> String

The address of the file that `problem` is about: the GKG zip of a batch, or
GDELT's list of the newest files.
"""
function _problem_url(recorder::GdeltRecorder, problem::_GdeltBatchProblem)::String

    if (isnothing(_batch_time(problem.name)) == true)
        return url(recorder.client, build(MyGdeltLatestFilesEndpointModel));
    end

    stamp = String(SubString(problem.name, 1, 14));
    return url(recorder.client, build(MyGdeltGkgFileEndpointModel, (stamp = stamp,)));
end

"""
    _seconds_until(recorder::GdeltRecorder, deadline::DateTime) -> Float64

The seconds from now, by the clock of the recorder, until `deadline`. Never negative.
"""
function _seconds_until(recorder::GdeltRecorder, deadline::DateTime)::Float64

    left = div(deadline - recorder.clock(), Millisecond(1)) / 1000.0;

    return max(left, 0.0);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    connect_recorder(root::AbstractString; client::GdeltClient = GdeltClient(retry_wait_seconds = [10.0, 10.0])) -> GdeltRecorder

Make a recorder from the two files of a root folder: `config/settings.toml`,
which says where to save and how often to ask GDELT, and `config/filters.toml`,
which says which rows of a GKG file to keep. Connecting makes no request to
GDELT, and writes no file when both files can be used.

### Arguments
- `root::AbstractString`: the root folder, e.g. the folder of this repository.
- `client::GdeltClient`: the client that makes the requests. The default client tries a failed request three times, 10 seconds apart; the record loop then tries again in its next cycle.

### Returns
- `GdeltRecorder`: the recorder, ready to pass to [`record!`](@ref) or to [`record_once!`](@ref).

### Throws
- `GdeltRecorderHalt`: when a file is missing or cannot be used. The reason names the file and the key. The halt is also written as the `halted` heartbeat, to the data folder that the settings file names under `data_dir`, or to `data` under `root` when the settings file names no data folder that can be read, so that the watchdog reports the halt.

### Example
```julia
recorder = connect_recorder(pwd());
record!(recorder; duration_seconds = 120);
```
"""
function connect_recorder(root::AbstractString;
    client::GdeltClient = GdeltClient(retry_wait_seconds = [10.0, 10.0]))::GdeltRecorder

    root = abspath(root);

    # the settings. The halt for a setting that cannot be used goes to the data
    # folder that the settings file names, which is where the watchdog reads -
    settings = nothing;
    try
        settings = _load_settings(joinpath(root, "config", "settings.toml"), root);
    catch exception
        if (isa(exception, GdeltRecorderHalt) == false)
            rethrow();
        end
        _halt_before_start!(_halt_data_dir(root), exception.reason);
    end

    # the filters -
    filters_path = joinpath(root, "config", "filters.toml");
    if (isfile(filters_path) == false)
        _halt_before_start!(settings.data_dir, "The filter file $(filters_path) was not found.");
    end
    filters = nothing;
    try
        filters = _load_filters(filters_path);
    catch exception
        if (isa(exception, ArgumentError) == false)
            rethrow();
        end
        _halt_before_start!(settings.data_dir, exception.msg);
    end

    return GdeltRecorder(client, root, settings, filters);
end

"""
    record!(recorder::GdeltRecorder; duration_seconds::Union{Nothing,Real} = nothing,
        exit_process::Bool = false) -> GdeltRecorder

Record GDELT GKG batches until the recorder is stopped, or for `duration_seconds`.
This call blocks. Each cycle reads GDELT's list of the newest files and records
pending batches in timestamp order, up to the configured catch-up limit.
The recorder can reconstruct quarter-hour slots from the checkpoint. For
batches seen between those slots, it saves the filename, size, and checksum
so a later cycle or a restart can retry the download.

The method takes the lock of the data folder, and gives the lock back when the
run ends. While the run goes on, the heartbeat is rewritten every 15 seconds.

A run ends in one of six ways:

- The time of a timed run is up. The method returns, and the last heartbeat says `finished`.
- [`stop!`](@ref) is called from another task. The method returns after the batch in progress, and the last heartbeat says `stopped`. A stop that was asked for before the run started ends the run before its first cycle.
- The run is interrupted by Control+C in the REPL. The method returns, at once or after the batch in progress, and the last heartbeat says `stopped`.
- The Julia process exits, which is what Control+C and `kill` do to a script. The method does not return. A function that the method registered with `atexit` writes the last heartbeat, which says `stopped`, and Julia releases the lock at the end of the process. With `exit_process = true`, that function also removes the PID file, releases the data folder, and ends the process itself.
- The recorder halts, e.g. on a disk that is nearly full. The method throws a [`GdeltRecorderHalt`](@ref), and the last heartbeat says `halted`, with the reason.
- An unexpected error. The method throws the error, and the last heartbeat says `crashed`, with the error.

### Arguments
- `recorder::GdeltRecorder`: the recorder, from [`connect_recorder`](@ref).
- `duration_seconds::Union{Nothing,Real}`: how long to record, in seconds. The default, `nothing`, records until the recorder is stopped. The time is checked before each batch and before each cycle, so a run ends after the batch in progress.
- `exit_process::Bool`: what happens when the Julia process exits during the run. The value `true` is for a script whose only job is the recorder, as `scripts/record.jl`: the function that writes the last heartbeat then also removes the PID file, releases the data folder, and ends the process at once, with the exit code `0`, and no other `atexit` function of the process runs. Julia 1.10 can otherwise wait forever in its own exit after Control+C or `kill`. The default, `false`, leaves the end of the process to Julia.

### Returns
- `GdeltRecorder`: the recorder, whose fields hold the counters of the run.

### Throws
- `GdeltRecorderHalt`: when another recorder holds the data folder (no file is written then, because the data folder belongs to that recorder, and the `retry` field of the halt is `true`), when the disk is nearly full, when the checkpoint or pending batch file is damaged, or when GDELT changed the format of the GKG file.
- `ArgumentError`: when the recorder already runs, or `duration_seconds` is negative or not a finite number.

### Example
```julia
recorder = connect_recorder(pwd());
record!(recorder);
```
"""
function record!(recorder::GdeltRecorder; duration_seconds::Union{Nothing,Real} = nothing,
    exit_process::Bool = false)::GdeltRecorder

    if (recorder.running == true)
        throw(ArgumentError("record!: this recorder already runs"));
    end
    if (isnothing(duration_seconds) == false && (isfinite(duration_seconds) == false || duration_seconds < 0))
        throw(ArgumentError("record!: duration_seconds must be a number of seconds, zero or more, got $(duration_seconds)"));
    end

    data_dir = recorder.settings.data_dir;
    mkpath(data_dir);

    # the lock comes first. A halt here writes nothing: the data folder, with
    # its heartbeat and its log, belongs to the recorder that holds the lock -
    recorder.lock = _claim_lock!(data_dir);
    recorder.running = true;
    recorder.exit_process = exit_process;

    # Control+C and kill end a Julia script without an exception. The exit
    # function then writes the heartbeat of a stopped run. The exit function
    # is compiled here, and not at its first call: a signal can stop Julia in
    # the middle of compiling, and an exit function that needs the compiler at
    # that moment waits for it forever -
    if (recorder.exit_hook_set == false)
        exit_function = () -> _stop_at_exit!(recorder);
        precompile(_stop_at_exit!, (GdeltRecorder,));
        precompile(exit_function, ());
        atexit(exit_function);
        recorder.exit_hook_set = true;
    end

    try
        _start_run!(recorder);

        deadline = nothing;
        if (isnothing(duration_seconds) == false)
            deadline = recorder.clock() + Millisecond(round(Int, duration_seconds * 1000));
        end

        while (_should_stop(recorder, deadline) == false)

            _check_space(recorder; warn = true);
            recorder.cycles += 1;
            wait_seconds = _cycle!(recorder, deadline);

            # a timed run does not wait past its end -
            if (isnothing(deadline) == false)
                wait_seconds = min(wait_seconds, _seconds_until(recorder, deadline));
            end
            _wait!(recorder, wait_seconds);
        end

        # the Julia process is exiting, and the run has already ended -
        if (recorder.exiting == true)
            _wait_for_exit();
        end

        _end_run!(recorder, nothing);
    catch exception

        # the Julia process is exiting: this error is a timer or a connection
        # that Julia closed on its way out, and the run has already ended -
        if (recorder.exiting == true)
            _wait_for_exit();
        end

        _end_run!(recorder, exception);

        # an interrupt is a way to stop the recorder, not an error -
        if (isa(exception, InterruptException) == false)
            rethrow();
        end
    finally

        # the heartbeat task ends with its timer -
        recorder.running = false;
        recorder.exit_process = false;
        if (isnothing(recorder.beat_timer) == false)
            close(recorder.beat_timer);
            recorder.beat_timer = nothing;
        end

        # the lock is given back after the last heartbeat is written -
        if (isnothing(recorder.lock) == false)
            _release_lock!(recorder.lock);
            recorder.lock = nothing;
        end

        # a stop ends one run. The request is cleared here, and not when a run
        # starts: stop! can be called before the task of this method starts -
        recorder.stop_requested = false;
    end

    return recorder;
end

"""
    record_once!(recorder::GdeltRecorder) -> NamedTuple

Record the newest batch that GDELT lists, and return. The method takes the
lock of the data folder, checks the free space, saves the batch where the
continuous recorder saves a batch, and deletes the backups that are older than
seven days. The method does not move the checkpoint, `state/last_batch.txt`,
and writes no heartbeat, so the continuous recorder finds its state as the
continuous recorder left it.

### Arguments
- `recorder::GdeltRecorder`: the recorder, from [`connect_recorder`](@ref).

### Returns
- `NamedTuple`: with the fields `file::String` (the file name of the batch), `status::Symbol` (`:saved`, or `:skipped` for a batch that was already complete), `total::Int` (the rows of the GKG file), `matched::Int` (the rows saved), and `malformed::Int` (the rows with the wrong number of columns).

### Throws
- `GdeltRecorderHalt`: when another recorder holds the data folder, when the disk is nearly full, or when GDELT changed the format of the GKG file.
- `GdeltError`: when a request fails, or the download is bad, e.g. differs from the hash of GDELT's list. For a bad download, the `status` of the error is `200` and its `url` is the address of the file.
- `ArgumentError`: when the recorder already runs.

### Example
```julia
recorder = connect_recorder(pwd());
batch = record_once!(recorder);
```
"""
function record_once!(recorder::GdeltRecorder)::NamedTuple

    if (recorder.running == true)
        throw(ArgumentError("record_once!: this recorder already runs"));
    end

    data_dir = recorder.settings.data_dir;
    mkpath(data_dir);

    recorder.lock = _claim_lock!(data_dir);
    recorder.running = true;
    try
        _save_filters_copy!(recorder);
        _check_space(recorder; warn = true);

        # the newest batch, checked against GDELT's list -
        listing = _latest_gkg(recorder);
        empty!(recorder.expected);
        recorder.expected[listing.name] = (listing.size, listing.md5);

        result = (status = :skipped, total = 0, matched = 0, malformed = 0);
        if (_is_complete(data_dir, recorder.filters, listing.name) == false)
            zipbytes, verified, downloaded_at = _fetch_batch(recorder, listing.name);
            result = _store_batch!(zipbytes, listing.name, recorder.filters, data_dir;
                downloaded_at = downloaded_at, md5_verified = verified);
        end

        _prune_backups!(data_dir, recorder.filters; now_utc = recorder.clock());

        return (file = listing.name, status = result.status, total = result.total,
            matched = result.matched, malformed = result.malformed);
    catch exception

        # the two private errors of a batch, as the public errors of the package -
        if (isa(exception, _GdeltFormatChanged) == true)
            throw(GdeltRecorderHalt(sprint(showerror, exception)));
        end
        if (isa(exception, _GdeltBatchProblem) == true)
            throw(GdeltError(200, _problem_url(recorder, exception), exception.detail));
        end
        rethrow();
    finally
        recorder.running = false;
        empty!(recorder.expected);
        _release_lock!(recorder.lock);
        recorder.lock = nothing;
    end
end

"""
    stop!(recorder::GdeltRecorder) -> GdeltRecorder

Ask a recorder that runs in another task to stop. The [`record!`](@ref) method
returns after the batch in progress, or within about a second when the
recorder waits between two cycles.

A stop ends one run. A stop that is asked for before a run has started, as in
the example, where the task of `record!` has not run yet when `stop!` is
called, ends that run before its first cycle: the run makes no request, and
its last heartbeat says `stopped`. The run after it records as usual.

### Example
```julia
recorder = connect_recorder(pwd());
task = @async record!(recorder);
stop!(recorder);
wait(task);
```
"""
function stop!(recorder::GdeltRecorder)::GdeltRecorder

    recorder.stop_requested = true;

    return recorder;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
