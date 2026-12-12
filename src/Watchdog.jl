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
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the states of a recorder that runs, and the states of a recorder that has ended on purpose -
const _RUNNING_STATES = ["starting", "working", "waiting", "retrying"];
const _ENDED_ON_PURPOSE_STATES = ["finished", "stopped"];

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
        _write_atomic(_heartbeat_path(data_dir), _toml_text(beat));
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
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
