# Recorder API

The call `connect_recorder(root)` reads the settings and filters under `root`. For a continuing collection, `record!(recorder)` catches up from the saved checkpoint. Request a stop from another Julia task with `stop!(recorder)`.

For a single batch, `record_once!(recorder)` returns the newest file's name, its status, and counts of total, matched, and malformed rows. A status of `:skipped` means the batch was already complete. All three counts are `0` because the call processed no rows. The batch metadata in `matches/<version>/<stamp>.meta.toml` holds the original counts.

```@docs
connect_recorder
record_once!
record!
stop!
```

## Check a run

The call `check_recorder(data_dir)` reads the heartbeat and recent log entries from the recorder's data folder. The [recorder guide](../recorder.md) explains the health report, the settings and filters, and how to restart after a halt.

```@docs
check_recorder
GdeltRecorderHalt
```

## Recorder types

```@docs
GdeltRecorder
GdeltRecorderSettings
GdeltFilters
```
