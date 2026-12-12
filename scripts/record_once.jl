# =============================================================================
# GdeltSDK | record the newest batch once
# =============================================================================
# Saves the rows of the newest GDELT GKG batch that match config/filters.toml,
# and exits. Run from the repository folder:
#
#   julia --project=. --startup-file=no scripts/record_once.jl
#
# The script saves the batch in the data folder of config/settings.toml, where
# the continuous recorder, scripts/record.jl, saves its batches. The script
# does not run while the continuous recorder runs, because one recorder at a
# time holds the data folder. The script does not move the checkpoint of the
# continuous recorder, state/last_batch.txt.
#
# To use the config/ folder of another root folder, name that root folder:
#
#   julia --project=. --startup-file=no scripts/record_once.jl /path/to/root
#
# The script ends with an error, and the exit code 1, when the batch cannot be
# recorded, e.g. when GDELT does not answer.
# =============================================================================
using GdeltSDK

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));

# the root folder: the first argument, or the folder of this repository -
root = _PATH_TO_ROOT;
if (isempty(ARGS) == false)
    root = abspath(ARGS[1]);
end

recorder = connect_recorder(root);
batch = record_once!(recorder);

println("batch       ", batch.file);
if (batch.status == :skipped)
    println("status      already saved for these filters, so nothing was downloaded");
else
    println("status      saved");
    println("rows        ", batch.total);
    println("matched     ", batch.matched);
    println("malformed   ", batch.malformed);
end
println("saved in    ", joinpath(recorder.settings.data_dir, "matches", recorder.filters.version));
