# Running the GKG recorder

The recorder saves English-language Global Knowledge Graph (GKG) records that match a keyword or theme. Each row describes one article and includes its address, names, themes, and tone. Choose the filters in `config/filters.toml` and the destination in `config/settings.toml` before starting a collection. The supplied keywords are examples.

From the repository folder, start a continuous run, a timed run, or a single batch with one of these commands.

```bash
# Run until Control+C.
julia --project=. --startup-file=no scripts/record.jl

# Run for 120 seconds.
julia --project=. --startup-file=no scripts/record.jl 120

# Save the newest batch once.
julia --project=. --startup-file=no scripts/record_once.jl
```

Both scripts take an operating system lock on `state/recorder.lock` in the data directory. A paused recorder keeps the lock until its process exits or releases it. Leave this file in place between runs so all writers lock the same file. When upgrading, stop any older recorder that shares the directory before starting the new version.

The single-batch command leaves the continuous recorder’s checkpoint in place. To run the recorder from a Julia program, see the [recorder API](api/recorder.md).

## One cycle and catch-up

1. The recorder reads the latest English file inventory and selects the GKG ZIP with a positive size and a valid MD5 hash. The recorder retries the inventory if the GKG entry is missing or its timestamp is more than two hours ahead of the computer’s clock.
2. The checkpoint records the last batch saved, found complete, or given up. On the first run the recorder sets the checkpoint to the quarter-hour immediately before the newest batch and processes that batch. After a stop it works forward from the checkpoint, oldest first. If the checkpoint is ahead of the inventory, the recorder logs a warning and waits for GDELT to publish a later batch.
3. For each pending batch, the recorder checks for complete output under the current filter version. Otherwise it uses a readable backup or fetches the ZIP. When the recorder has the size and MD5 from the inventory, it checks both against the ZIP, including a backup. For a batch without a recorded hash, extracting the ZIP verifies the archive member’s own checksum.
4. The recorder filters the rows, saves the backup and matching rows, writes the batch metadata, and advances the checkpoint. After a successful cycle it prunes eligible backups and waits `poll_seconds` before checking again.

If GDELT lists a batch between quarter-hour slots, the recorder saves its filename, size, and MD5 before trying the download. For example, if the 00:37 ZIP is unavailable and the inventory advances to 00:45, both batches stay pending across a restart. With room for both under the catch-up limit, the recorder retries 00:37 first.

The catch-up limit counts both scheduled slots and batches listed between slots. The recorder keeps the newest `max_catchup_batches` pending batches. It writes the skipped range and reason to `state/missing_batches.txt`. The default of 672 batches covers seven days when all batches fall on quarter-hour slots. A batch timestamp labels the file. Use `downloaded_at_utc` for the recorder’s download time. Neither timestamp establishes when the article was published.

## Retries and halts

After consecutive failed cycles, the recorder waits 30, 60, 120, 240, then 300 seconds before trying again. Further failures wait 300 seconds each. A successful cycle resets the delay. Within a single request the continuous script also retries a lost connection, HTTP 429, or a server error twice, with ten seconds between attempts.

| Failure | What happens to the pending batch |
|---|---|
| Unreachable host, rejected inventory, or an HTTP error other than 404 or 410 | The recorder retries the cycle. The failure does not count against the batch. |
| HTTP 404 for a batch less than six hours old | GDELT can list a batch before the ZIP is available. The recorder retries without counting the 404. A missing quarter-hour batch can hold up later saves for six hours. |
| HTTP 404 for a batch at least six hours old, with a newer batch in the inventory | Two consecutive attempts to fetch that batch ending in 404 mark it missing. A different batch-fetch error resets the count. An intervening inventory failure leaves the count in place. |
| HTTP 404 for the newest batch at least six hours old, HTTP 410, a damaged or empty archive, or a size or hash mismatch | After eight counted failures for the batch, the recorder writes the reason to the missing-batches file and advances. |
| Every nonblank row has the wrong number of columns | The recorder halts and reports a possible format change. If only some rows have the wrong width, it counts them and processes the others. |
| Free space falls below `stop_free_gb`, or the configuration, checkpoint, or pending batch file fails validation | The recorder halts. Read the reason in the heartbeat or the script output, correct the cause, and restart. |

The continuous script exits with status `0` on a deliberate stop, a finished timed run, or a halt requiring operator action. Another recorder holding the data folder gives status `75`. An unexpected exception gives status `1`. Control+C and an ordinary `kill` release the lock and leave a `stopped` heartbeat. After a forced kill the operating system releases the lock. The last heartbeat and PID file can remain on disk. The next recorder can reclaim the PID file of a dead process.

## Matching and filter versions

Set `keywords` and `themes` to lists of strings in `config/filters.toml`. At least one list must contain a usable entry. A match on any one field saves the original row.

| GKG field | Match |
|---|---|
| Themes and V2Themes (columns 8 and 9) | A whole theme code, including case. |
| V2Persons, V2Organizations, and AllNames (13, 15, and 24) | A keyword within one semicolon-separated name, after removal of any trailing numeric character offset. |
| Article address (5) | A keyword in the URL. |
| Extras (27) | A keyword inside the `PAGE_TITLE` element, when present. HTML character references retain their literal spelling. |

Keywords match whole words or phrases, ignoring case and treating punctuation as spaces. For example, `nfl` matches `NFL-week` and misses `inflation`. List each word form you want. A passing mention can match, an article-body-only mention can be missed, and two sites carrying the same story can both contribute rows.

The version is the first 12 hexadecimal digits of the SHA-256 hash of the entire filter file. Even editing a comment creates a new version. Restart the recorder to load the change. The checkpoint is shared across filter versions, so a restart applies the new filters to pending batches. Earlier matches stay in their original version directory. The recorder has no command to reapply filters to historical backups.

## Saved files

Paths in this table start at `data_dir`.

| Path | Contents |
|---|---|
| `raw_zips/<stamp>.gkg.csv.zip` | Original archive. Cleanup removes a backup only when the batch is more than seven days old and its output is complete for the active filters. |
| `matches/<version>/filters.toml` | Exact filter file used for the version. |
| `matches/<version>/<stamp>.gkg.tsv.gz` | Original matching rows with all 27 fields, including tone. A batch with zero matches still produces a valid gzip file. |
| `matches/<version>/<stamp>.meta.toml` | Source filename, batch time, download time, filter version, total, matched and malformed row counts, and `md5_verified`. A reused backup takes its download time from its modification time. |
| `state/last_batch.txt` | Continuous recorder’s checkpoint. |
| `state/off_grid.tsv` | Pending inventory entries for batches listed between quarter-hour slots. The recorder removes this file once all entries have been processed or logged as missing. |
| `state/missing_batches.txt` | Batches given up or skipped, with reasons. Created when needed. |
| `state/recorder.lock` | Permanent file used to obtain exclusive access. Its presence alone is normal, even when the recorder is stopped. |
| `state/recorder.pid` | Identifies the owner during a run. An orderly shutdown removes this file. |
| `state/heartbeat.toml` | Current run state, times and counters, or a halt reason. |
| `logs/recorder.log` | Timestamped recorder messages. |

The recorder publishes the matches and metadata through temporary files and writes the metadata last. On a repeat, the metadata must name the same source and the gzip must decompress with exactly the recorded number of matching rows. An incomplete pair can be rebuilt from the backup. Cleanup leaves the saved matches in place.

## Settings

Edit `config/settings.toml` under the recorder root. A valid empty settings file uses the defaults. Unknown keys halt startup.

| Key | Default | Meaning |
|---|---:|---|
| `data_dir` | `data` | Output directory. A relative path starts at the recorder root. |
| `poll_seconds` | 60 | Seconds to wait after a successful cycle. The minimum is one second. |
| `max_catchup_batches` | 672 | Maximum pending batches to process after an interruption. The effective minimum is one. |
| `warn_free_gb` | 10 | Log a warning below this many decimal gigabytes free on the data volume. |
| `stop_free_gb` | 2 | Halt below this many decimal gigabytes free. |

## macOS background jobs

From the repository folder, use the launchd script to manage the two per-user jobs. To replace jobs installed by an earlier version, run the install command again. Stop a recorder started by hand before installing the jobs.

```bash
# Inspect the two job definitions.
bash scripts/launchd.sh show

# Install or replace the jobs and start them.
bash scripts/launchd.sh install

# Check the jobs and run the watchdog once.
bash scripts/launchd.sh status

# Stop the jobs and remove their definitions.
bash scripts/launchd.sh uninstall
```

The recorder starts at login and runs under `caffeinate -i` to prevent idle sleep while it records. Installation uses Julia from `PATH` or the executable named by `JULIA`. After exit `1` or `75`, launchd starts the recorder again with a 30-second throttle. Exit `0` leaves the job stopped. To restart it after correcting a halt or changing filters, run `bash scripts/launchd.sh install`.

The watchdog runs every ten minutes and requests a macOS notification when the recorder needs attention. Both jobs run on the same Mac and require a user login after reboot. Their console output goes to `data/logs/` under the repository even when the recorder uses another data directory. The console logs are `recorder.out.log`, `recorder.err.log`, and `watchdog.log`.

## Heartbeat and watchdog

Run `julia --project=. --startup-file=no scripts/watchdog.jl` to check the configured directory. To check a different directory, supply its path as the final argument. The watchdog returns `0` for healthy and `1` when it finds a problem.

The continuous recorder updates its heartbeat at state changes and about every 15 seconds while running. The heartbeat records the process ID, update and start times, filter version, newest available and finished batches, backlog, space, failed cycles and last successful cycle. Its counters distinguish saved, already complete and abandoned batches, as well as total, matching and malformed rows. The `last_batch_unix` field measures checkpoint progress. The `last_saved_unix` field measures when a batch was last saved or found complete. Giving up on a batch advances only the checkpoint.

For a running state (`starting`, `working`, `waiting`, or `retrying`), the default limits are 300 seconds since the last heartbeat and 2,700 seconds (45 minutes) without a save. In a new data directory, the save clock starts with the first run. A restart restores the previous heartbeat’s last-save time when available, so the watchdog can report an overdue save immediately. For a legacy heartbeat the watchdog uses `last_batch_unix` when `last_saved_unix` is absent. The watchdog reports missing, unreadable, stale, halted, or crashed heartbeats as unhealthy. A deliberately `stopped` or `finished` run counts as healthy and records no new data. The report includes up to five recent log warnings or errors.

Set `STALE_SECONDS` or `NO_BATCH_SECONDS` in the watchdog environment to change the two limits. Set `NOTIFY=1` to request a macOS notification on an unhealthy check.
