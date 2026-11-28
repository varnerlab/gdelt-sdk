# Start here: processes the latest GDELT GKG batch once, then exits.
# Run from the gdelt-sdk folder:
#   julia --project=. bin/run_once.jl
#
# Load the recorder code
include(joinpath(@__DIR__, "..", "src", "GdeltRecorder.jl"))
using .GdeltRecorder

# Use the config and data folders inside this repository
root = normpath(joinpath(@__DIR__, ".."))
result = GdeltRecorder.run_once(joinpath(root, "config", "filters.toml"), joinpath(root, "data"))
# Show the file name, status and row counts
println(result)
