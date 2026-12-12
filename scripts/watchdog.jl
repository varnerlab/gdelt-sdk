# =============================================================================
# GdeltSDK | the recorder watchdog
# =============================================================================
# Reads the heartbeat of the recorder, and reports a recorder that has died,
# halted, or crashed, or that has saved no batch for too long. Run from the
# repository folder:
#
#   julia --project=. --startup-file=no scripts/watchdog.jl          check the data folder of config/settings.toml
#   julia --project=. --startup-file=no scripts/watchdog.jl data     check the data folder that is named
#
# The script exits with 0 when the recorder is healthy, and with 1 when not, so
# cron or launchd can use the script as it is. The scripts/launchd.sh script
# runs the watchdog every 10 minutes with NOTIFY=1.
#
# A watchdog is needed because a recorder that dies leaves no message: its
# files stop growing. GDELT keeps its old batches, so a recorder that is
# started again fetches the batches that it missed, up to max_catchup_batches
# of config/settings.toml.
#
# Options, through the environment:
#   STALE_SECONDS=300       a heartbeat older than this means a dead or stuck recorder
#   NO_BATCH_SECONDS=2700   no batch saved for this long is reported: 45 minutes,
#                           three of GDELT's 15-minute batches
#   NOTIFY=1                also raise a macOS notification when the recorder is not healthy
# =============================================================================
using GdeltSDK
using Dates
import TOML

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));

const STALE_SECONDS = parse(Float64, get(ENV, "STALE_SECONDS", "300"));
const NO_BATCH_SECONDS = parse(Float64, get(ENV, "NO_BATCH_SECONDS", "2700"));
const NOTIFY = (get(ENV, "NOTIFY", "0") == "1");

"""
    data_folder(root::String, arguments::Vector{String}) -> String

The data folder to check: the first argument of the command line, or the
`data_dir` of `config/settings.toml` under `root`, or `data` under `root` when
`root` has no settings file. A relative `data_dir` starts at `root`.

### Throws
- `ArgumentError`: when the settings file is not TOML, or its `data_dir` is not the path of a folder.
"""
function data_folder(root::String, arguments::Vector{String})::String

    if (isempty(arguments) == false)
        return abspath(arguments[1]);
    end

    path = joinpath(root, "config", "settings.toml");
    if (isfile(path) == false)
        return joinpath(root, "data");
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
    notify(title::String, message::String) -> Nothing

Raise a notification on macOS, when the `NOTIFY` environment variable is `1`.
The function does nothing on another system. A notification that cannot be
raised is not an error: the report is already printed.
"""
function notify(title::String, message::String)::Nothing

    if (NOTIFY == false || Sys.isapple() == false)
        return nothing;
    end

    try
        script = "display notification \"$(message)\" with title \"$(title)\"";
        run(pipeline(`osascript -e $(script)`; stdout = devnull, stderr = devnull));
    catch
        # the report is already printed -
    end

    return nothing;
end

"""
    main(root::String, arguments::Vector{String}) -> Int

Check the recorder of the root folder `root` once, print the report, and
return the exit code of the script: `0` for a healthy recorder, `1` otherwise.
A settings file that cannot be used is reported as a recorder that is not healthy.
"""
function main(root::String, arguments::Vector{String})::Int

    # the data folder, and what its heartbeat says -
    folder = "";
    healthy = false;
    lines = String[];
    try
        folder = data_folder(root, arguments);
        healthy, lines = check_recorder(folder; stale_seconds = STALE_SECONDS, no_batch_seconds = NO_BATCH_SECONDS);
    catch exception
        if (isa(exception, ArgumentError) == false)
            rethrow();
        end
        folder = "not known";
        lines = [exception.msg];
    end

    println("=" ^ 78);
    println("GDELT recorder watchdog  ", Dates.format(now(UTC), dateformat"yyyy-mm-ddTHH:MM:SS"), " UTC");
    println("data folder              ", folder);
    println("=" ^ 78);
    for line ∈ lines
        println(line);
    end
    println("-" ^ 78);
    if (healthy == true)
        println("HEALTHY");
    else
        println("UNHEALTHY");
    end
    println("=" ^ 78);
    flush(stdout);

    if (healthy == false)
        notify("GDELT recorder", "The recorder needs attention. See the report of the watchdog.");
        return 1;
    end

    return 0;
end

# run only when Julia was started with this script, so that the tests can load the file -
if (abspath(PROGRAM_FILE) == @__FILE__)
    exit(main(_PATH_TO_ROOT, String.(ARGS)));
end
