# =============================================================================
# GdeltSDK | the heartbeat of the recorder
# =============================================================================
# A recorder that dies leaves no message: its files stop growing. So the
# recorder rewrites one small file, state/heartbeat.toml, every few seconds
# for as long as the recorder runs, and a second program, the watchdog, reads
# that file and reports a recorder that has died, halted, or crashed, or that
# has saved no batch for too long.
#
# The heartbeat holds the state of the recorder, one of:
#
#   starting   the run has started, and no request was made yet
#   working    a batch is being downloaded, filtered, or saved
#   waiting    the last cycle worked, and the recorder waits for the next cycle
#   retrying   the last cycle failed, and the recorder waits to try again
#   finished   a timed run reached its end
#   stopped    the run was stopped on purpose, by Control+C, kill, or stop!
#   halted     the run ended on a problem that a restart cannot fix
#   crashed    the run ended on an error that nobody expected
#
# The first four states are of a recorder that runs. The last four states are
# of a recorder that has ended, and the heartbeat is then never rewritten.
#
# The check_recorder function is the watchdog's reading of the heartbeat. A
# recorder is healthy when it runs, its heartbeat is fresh, and a batch was
# saved in the last 45 minutes, or when its run ended on purpose.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the states of a recorder that runs, and the states of a recorder that has ended on purpose -
const _RUNNING_STATES = ["starting", "working", "waiting", "retrying"];
const _ENDED_ON_PURPOSE_STATES = ["finished", "stopped"];

# the health check reads this many bytes from the end of the log, and shows this many warnings and errors -
const _LOG_TAIL_BYTES = 64 * 1024;
const _LOG_PROBLEM_LINES = 5;

# the counters of a heartbeat, in the order the health check prints them -
const _COUNTER_KEYS = ["cycles", "batches_saved", "batches_repeat", "batches_given_up",
    "rows_total", "rows_matched", "rows_malformed"];

"""
    _heartbeat_path(data_dir::AbstractString) -> String

The path of the heartbeat, `state/heartbeat.toml`.
"""
function _heartbeat_path(data_dir::AbstractString)::String
    return joinpath(data_dir, "state", "heartbeat.toml");
end

"""
    _write_heartbeat!(data_dir::AbstractString, fields::Dict{String,Any}) -> Nothing

Write the heartbeat of the data folder `data_dir`: the time in UTC (`time`), the
same time in seconds since 1970 (`unix`), the process id (`pid`), and `fields`.
A field whose value is `nothing` is left out, because TOML has no such value.

The heartbeat is written under a temporary name and then renamed, so the
watchdog reads the old heartbeat or the new heartbeat, and never half of one.
A heartbeat that cannot be written, e.g. on a full disk, is reported on the
screen and does not stop the recorder.
"""
function _write_heartbeat!(data_dir::AbstractString, fields::Dict{String,Any})::Nothing

    beat = Dict{String,Any}("time" => _utc_text(now(UTC)), "unix" => time(), "pid" => getpid());
    for (key, value) ∈ fields
        if (isnothing(value) == false)
            beat[key] = value;
        end
    end

    try
        _write_atomic(_heartbeat_path(data_dir), _toml_text(beat); sync = false);
    catch exception
        println("Could not write the heartbeat: ", sprint(showerror, exception));
    end

    return nothing;
end

"""
    _halt_message(reason::AbstractString) -> String

The line that the log and the heartbeat hold for a halt: the reason, and what to do.
"""
function _halt_message(reason::AbstractString)::String
    return "Halted: $(rstrip(reason, '.')). Fix this, then start the recorder again.";
end

"""
    _heartbeat_number(beat::AbstractDict, key::String) -> Union{Nothing,Float64}

The number under `key` in the heartbeat `beat`, or `nothing` when the heartbeat
holds no number there. A heartbeat is a file, and a file can hold anything.
"""
function _heartbeat_number(beat::AbstractDict, key::String)::Union{Nothing,Float64}

    value = get(beat, key, nothing);
    if (isa(value, Real) == false || isa(value, Bool) == true)
        return nothing;
    end

    return Float64(value);
end

"""
    _heartbeat_text(beat::AbstractDict, key::String) -> String

The value under `key` in the heartbeat `beat`, as text, or `"?"` when the
heartbeat does not hold `key`.
"""
function _heartbeat_text(beat::AbstractDict, key::String)::String

    if (haskey(beat, key) == false)
        return "?";
    end

    return string(beat[key]);
end

"""
    _recent_problems(data_dir::AbstractString) -> Vector{String}

The last five warnings and errors of `logs/recorder.log`, oldest first, each
indented by two spaces and cut to 300 characters.

Only the last 64 KB of the log are read, because the log grows for as long as
the recorder runs, and the watchdog reads the log every few minutes. A line
that begins before the last 64 KB is not shown.
"""
function _recent_problems(data_dir::AbstractString)::Vector{String}

    path = joinpath(data_dir, "logs", "recorder.log");
    if (isfile(path) == false)
        return String[];
    end

    # the end of the log. One byte more than the 64 KB is read: the text up to
    # the first line break is then the rest of a line that began earlier -
    tail = UInt8[];
    cut = false;
    io = open(path, "r");
    try
        bytes = filesize(io);
        if (bytes > _LOG_TAIL_BYTES)
            seek(io, bytes - _LOG_TAIL_BYTES - 1);
            cut = true;
        end
        tail = read(io);
    finally
        close(io);
    end

    lines = split(String(tail), '\n');
    if (cut == true)
        popfirst!(lines);
    end

    # walk back from the newest line -
    found = String[];
    for index ∈ length(lines):-1:1
        if (length(found) >= _LOG_PROBLEM_LINES)
            break;
        end
        line = lines[index];
        if (occursin(" WARN ", line) == true || occursin(" ERROR ", line) == true)
            push!(found, "  " * first(line, 300));
        end
    end

    return reverse(found);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 300.0,
        no_batch_seconds::Float64 = 2700.0) -> Tuple{Bool,Vector{String}}

Say whether the recorder of the data folder `data_dir` is healthy, from the
heartbeat that the recorder writes, `state/heartbeat.toml`, and from the end of
its log, `logs/recorder.log`. The function reads the two files and changes nothing.

The recorder is healthy in two cases:

- The recorder runs: the state of the heartbeat is `starting`, `working`, `waiting`, or `retrying`, the heartbeat is at most `stale_seconds` old, and a batch was saved at most `no_batch_seconds` ago.
- The run ended on purpose: the state is `finished` or `stopped`. Nothing is recorded then, and the report says so.

In every other case the recorder is not healthy: no heartbeat, a heartbeat that
cannot be read, a heartbeat with the state `halted` or `crashed` or with a
state that the recorder never writes, a heartbeat that is too old (the recorder
is dead or stuck), and no saved batch for too long (GDELT is late, or the
internet is down).

The time of the last saved batch is the `last_saved_unix` of the heartbeat,
which moves when a batch is saved or found complete on disk. A batch that the
recorder gave up on does not move that time, so a recorder that gives up on
every batch is reported. A heartbeat with no `last_saved_unix`, from a recorder
older than this package, is judged by its `last_batch_unix`.

### Arguments
- `data_dir::AbstractString`: the data folder of the recorder.
- `now_unix::Float64`: the time of the check, in seconds since 1970. The default is now.
- `stale_seconds::Float64`: the oldest heartbeat of a recorder that runs. The default is `300`; the recorder writes a heartbeat every 15 seconds.
- `no_batch_seconds::Float64`: the longest time without a saved batch. The default is `2700`, which is 45 minutes, three of GDELT's 15-minute batches.

### Returns
- `Tuple{Bool,Vector{String}}`: whether the recorder is healthy, and the lines of the report: what the heartbeat says, the last warnings and errors of the log, and, for a recorder that is not healthy, what is wrong.

### Example
```julia
healthy, lines = check_recorder(joinpath(pwd(), "data"));
```
"""
function check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 300.0,
    no_batch_seconds::Float64 = 2700.0)::Tuple{Bool,Vector{String}}

    # the heartbeat -
    path = _heartbeat_path(data_dir);
    if (isfile(path) == false)
        return (false, ["No heartbeat file at $(path).",
            "The recorder has not started, or the recorder uses a different data folder."]);
    end
    beat = TOML.tryparsefile(path);
    if (isa(beat, TOML.ParserError) == true)
        return (false, ["The heartbeat file $(path) could not be read: " * sprint(showerror, beat)]);
    end

    state = _heartbeat_text(beat, "state");
    beat_unix = _heartbeat_number(beat, "unix");

    # the time of the last saved batch. A heartbeat of the recorder before this
    # package has no last_saved_unix, and is judged by the time of its checkpoint -
    saved_unix = _heartbeat_number(beat, "last_saved_unix");
    if (isnothing(saved_unix) == true && haskey(beat, "last_saved_unix") == false)
        saved_unix = _heartbeat_number(beat, "last_batch_unix");
    end

    # the counters, when the heartbeat holds a table of them -
    counters = get(beat, "counters", nothing);
    if (isa(counters, AbstractDict) == false)
        counters = Dict{String,Any}();
    end

    # what the heartbeat says -
    lines = String[];
    push!(lines, "state            $(state)");
    push!(lines, "process          $(_heartbeat_text(beat, "pid"))");
    if (isnothing(beat_unix) == false)
        push!(lines, "heartbeat age    $(round(now_unix - beat_unix; digits = 1)) s");
    end
    push!(lines, "uptime           $(_heartbeat_text(beat, "uptime_seconds")) s");
    push!(lines, "newest on GDELT  $(_heartbeat_text(beat, "latest_available"))");
    push!(lines, "newest finished  $(_heartbeat_text(beat, "latest_done"))");
    push!(lines, "batches behind   $(_heartbeat_text(beat, "behind_batches"))");
    if (isnothing(saved_unix) == false)
        push!(lines, "last batch saved $(round((now_unix - saved_unix) / 60; digits = 1)) minutes ago");
    end
    push!(lines, "failed cycles    $(_heartbeat_text(beat, "failures")) in a row");
    push!(lines, "free disk        $(_heartbeat_text(beat, "free_gb")) GB");
    for key ∈ _COUNTER_KEYS
        push!(lines, rpad(key, 17) * _heartbeat_text(counters, key));
    end

    given_up = _heartbeat_number(counters, "batches_given_up");
    if (isnothing(given_up) == false && given_up > 0)
        push!(lines, "Note: $(_heartbeat_text(counters, "batches_given_up")) batch(es) are missing from the " *
            "saved data. See state/missing_batches.txt.");
    end

    # the last warnings and errors of the log -
    recent = _recent_problems(data_dir);
    if (isempty(recent) == false)
        push!(lines, "");
        push!(lines, "Recent warnings and errors in logs/recorder.log:");
        append!(lines, recent);
    end

    # a run that ended on purpose -
    if (in(state, _ENDED_ON_PURPOSE_STATES) == true)
        push!(lines, "");
        push!(lines, "The recorder ended its run on purpose. Nothing is being recorded now.");
        return (true, lines);
    end

    # what is wrong, if anything -
    problems = String[];
    if (state == "halted")
        push!(problems, string(get(beat, "reason", "The recorder halted.")));
    elseif (state == "crashed")
        push!(problems, string(get(beat, "reason", "The recorder crashed.")));
        push!(problems, "A recorder that scripts/launchd.sh started restarts by itself within a minute.");
    elseif (in(state, _RUNNING_STATES) == false)
        push!(problems, "The heartbeat holds the state $(repr(state)), which the recorder never writes.");
    elseif (isnothing(beat_unix) == true)
        push!(problems, "The heartbeat holds no number under `unix`, the time the heartbeat was written.");
    elseif (now_unix - beat_unix > stale_seconds)
        push!(problems, "The heartbeat is $(round(now_unix - beat_unix; digits = 1)) s old " *
            "(limit $(stale_seconds) s). The recorder is dead or stuck.");
    elseif (isnothing(saved_unix) == true)
        push!(problems, "The heartbeat holds no number under `last_saved_unix`, the time of the last saved batch.");
    elseif (now_unix - saved_unix > no_batch_seconds)
        push!(problems, "No batch was saved for $(round((now_unix - saved_unix) / 60; digits = 1)) minutes " *
            "(limit $(round(no_batch_seconds / 60; digits = 1)) minutes). GDELT may be late, or the internet may be down.");
    end

    if (isempty(problems) == true)
        return (true, lines);
    end

    return (false, vcat(lines, "", problems));
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
