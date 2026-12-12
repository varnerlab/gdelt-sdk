# =============================================================================
# GdeltSDK | the recorder entry point
# =============================================================================
# Saves the rows of every new GDELT GKG batch that match config/filters.toml,
# until the recorder is stopped. Run from the repository folder:
#
#   julia --project=. --startup-file=no scripts/record.jl        record until stopped
#   julia --project=. --startup-file=no scripts/record.jl 120    record for 120 seconds
#
# The recorder asks GDELT whether a new batch is out, saves every new batch, and
# fetches the batches that it missed while it was stopped. The time between two
# questions is poll_seconds, which config/settings.toml sets to 60 seconds. The
# other settings are in config/settings.toml too, and the filters are in
# config/filters.toml.
#
# To stop the recorder, press Control+C, or run kill with the process id that
# the heartbeat file, state/heartbeat.toml in the data folder, holds under pid.
# Both end the run as a stopped run: the last heartbeat says "stopped", and the
# lock of the data folder is given back. Julia prints a few lines about the
# signal on the way out. kill -9 ends the process at once: the last heartbeat
# then still says that the recorder runs, and the next start replaces the lock.
# A recorder that is stopped in its first seconds, while Julia compiles the
# recorder, can write "stopped" and then stay as a process. End that process
# with kill -9.
#
# Two other scripts go with this one. The scripts/launchd.sh script makes macOS
# start the recorder at login and start it again after a crash. The
# scripts/record_once.jl script records the newest batch and exits.
#
# Exit codes:
#   0     the run finished or was stopped, or the recorder halted on a problem
#         that starting again cannot fix, e.g. a disk that is nearly full. The
#         reason of a halt is printed, and is in logs/recorder.log.
#   1     the recorder crashed. The error is printed.
#   130   the process was ended by Control+C, as the shell reports it.
#   143   the process was ended by kill, as the shell reports it.
# =============================================================================
using GdeltSDK

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));

"""
    main(root::String, arguments::Vector{String}; client::GdeltClient = GdeltClient(retry_wait_seconds = [10.0, 10.0])) -> Int

Run the recorder of the root folder `root`, and return the exit code of the
script. The function does not return when Control+C or `kill` ends the
process: Julia then exits, and the recorder ends its run on the way out.

### Arguments
- `root::String`: the folder that holds `config/settings.toml` and `config/filters.toml`.
- `arguments::Vector{String}`: the arguments of the command line. The first argument, when given, is the number of seconds to record for.
- `client::GdeltClient`: the client that makes the requests to GDELT.

### Returns
- `Int`: the exit code, which is `0` for a run that finished or was stopped and for a halt, and `1` for a crash.
"""
function main(root::String, arguments::Vector{String};
    client::GdeltClient = GdeltClient(retry_wait_seconds = [10.0, 10.0]))::Int

    # how long to record: the first argument, in seconds. No argument records until stopped -
    duration_seconds = nothing;
    if (isempty(arguments) == false)
        duration_seconds = tryparse(Float64, arguments[1]);
        if (isnothing(duration_seconds) == true || isfinite(duration_seconds) == false || duration_seconds < 0)
            println("Halted: '$(arguments[1])' is not a number of seconds. To record for 120 seconds, run: " *
                "julia --project=. --startup-file=no scripts/record.jl 120");
            return 0;
        end
    end

    try
        recorder = connect_recorder(root; client = client);
        record!(recorder; duration_seconds = duration_seconds);
    catch exception

        # a halt is a problem that starting again cannot fix. The exit code is 0,
        # so that launchd does not start the recorder again and again -
        if (isa(exception, GdeltRecorderHalt) == true)
            println("Halted: ", exception.reason);
            return 0;
        end

        print(stderr, "Crashed: ");
        showerror(stderr, exception, catch_backtrace());
        println(stderr);
        return 1;
    end

    return 0;
end

# run only when Julia was started with this script, so that the tests can load the file -
if (abspath(PROGRAM_FILE) == @__FILE__)
    exit(main(_PATH_TO_ROOT, String.(ARGS)));
end
