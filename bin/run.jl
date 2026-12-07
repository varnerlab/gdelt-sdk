# Start here for continuous collection. Run from the gdelt-sdk folder:
#   julia --project=. bin/run.jl          run until you stop it (Control+C)
#   julia --project=. bin/run.jl 120      run for 120 seconds, then stop
#
# It checks GDELT every minute, saves every new batch, and fetches batches it
# missed while it was stopped. Settings are in config/settings.toml and the
# filters in config/filters.toml. To have macOS start it and restart it by
# itself, use bin/launchd.sh. For one batch only, use bin/run_once.jl.
#
# Exit codes: 0 = stopped on purpose, or halted because starting again would
# not help (see the log). 1 = crashed.
include(joinpath(@__DIR__, "..", "src", "GdeltRecorder.jl"))
using .GdeltRecorder

exit(GdeltRecorder.main(normpath(joinpath(@__DIR__, "..")), ARGS))
