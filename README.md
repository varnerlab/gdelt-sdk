# GDELT Recorder

Julia code that collects news records matching our topics from GDELT's Global Knowledge Graph (GKG).

**Version 2 (written 2026-12-07) can run by itself:** it checks GDELT every minute, saves each new batch, fetches batches it missed while it was stopped, writes a heartbeat file, and comes with a watchdog and a macOS setup that restarts it after a crash. **The version 2 code has not yet been run** (see "Testing so far"). It is an early version, and the keywords are temporary, so it is not ready for real data collection.

You can still process a single batch with `bin/run_once.jl`.

## Project

This is part of DSAI-1, **Prediction Markets and the Social Media Signal**, a Cornell MEng project (October 2026 to May 2027) advised by Prof. Jeffrey D. Varner. The project asks:

1. After an event, which responds first: the prediction market, or posts and news?
2. Do posts and news improve a forecast of the next price change beyond what the order book shows?

This repository covers the GDELT news data. Topic areas are economic data and Federal Reserve decisions, and sports (NFL, NBA and college basketball).

| Member | Area |
|---|---|
| Alexandra Chase | Market data |
| Samaa Zaman | Social media and news |
| Prince Annor | Modeling and statistics |
| Vivian Yin | Software infrastructure |

## Background

GDELT publishes English GKG files in batches, nominally every 15 minutes. Each row describes a news article using 27 tab-separated columns, such as themes, names and tone. **A row does not contain the full article text.**

## What the recorder does

Every `poll_seconds` (60 by default), one **cycle**:

1. **Reads GDELT's [latest-file list](http://data.gdeltproject.org/gdeltv2/lastupdate.txt)**, which names the newest English GKG file and gives its size and MD5 hash.
2. **Works out which batches are still to do:** every 15-minute slot after the last finished batch, up to the newest. See "Catching up" below.
3. **For each batch, oldest first:**
   - Downloads the zip. The newest batch is checked against the size and MD5 hash in the list; on a mismatch nothing is saved. Older batches are not in the list, so they cannot be checked that way (see below).
   - Saves a backup of the zip (an existing backup is not overwritten).
   - Skips the batch if it is already complete for this filter version.
   - Unzips and filters it, saves the matching rows as a gzip file, and then saves the batch details file, which marks the batch as complete.
   - Records the batch as finished in `data/state/last_batch.txt`.
4. **Removes eligible old backups** (see "Backup cleanup").
5. **Writes the heartbeat** and waits for the next cycle.

### Catching up

`data/state/last_batch.txt` holds the name of the newest finished batch. After a stop, the recorder fetches every slot after it, one batch at a time, oldest first. GDELT keeps its old files and names them by time (for example `20261128214500.gkg.csv.zip`), so the names can be worked out.

- **First run:** there is no `last_batch.txt`, so only the newest batch is fetched.
- **Long stop:** at most `max_catchup_batches` (672 = 7 days) are fetched. Older ones are written to `data/state/missing_batches.txt` and counted as missing in the heartbeat.
- **A batch GDELT does not have** (status 404) is tried in two cycles in a row and then given up. It is recorded in `missing_batches.txt` and the recorder moves on.
- **A batch that fails in another way** (damaged zip, wrong hash, server errors) is tried for up to 8 cycles and then given up the same way.
- **Older batches are not checked against GDELT's hash list**, because the list only covers the newest batch. They are only checked to be a zip file whose own checksums are valid. The details file says `md5_verified = false` for these batches.
- **A new filter version does not go back over earlier batches.** `last_batch.txt` does not depend on the filter version. The backup zips from the last seven days are kept, so those could be filtered again by a separate tool that does not exist yet.

### When something goes wrong

| What happens | What the recorder does |
|---|---|
| No internet, or GDELT cannot be reached | Logs it, waits 30 seconds, then 60, 120, 240, and 300 seconds at most, and tries again. Nothing is given up for this. The heartbeat state is `retrying`. |
| Server error (500 or above) | Tried again within the request (3 tries, 10 seconds apart), then the cycle fails and is retried later. |
| A damaged batch, or one GDELT does not have | See "Catching up". |
| The disk is nearly full (below `stop_free_gb`) | **Halts** (exit code 0, not restarted). It never deletes saved data to make room. |
| The filter or settings file is missing, empty or unreadable | **Halts**. |
| Every row of a batch has the wrong number of columns | **Halts**: GDELT probably changed the file layout, and the code needs updating. |
| A saved-state file is damaged | **Halts**, with a message saying which file to delete. |
| Another copy is already running | The second copy **halts**, so the first copy's files are not overwritten. |
| Anything else unexpected | **Crashes** (exit code 1). The restart service tries again after 30 seconds. |

A halt says what to fix in the log (`data/logs/recorder.log`) and in the heartbeat. Starting again without fixing it would only fail again, which is why a halt is not restarted automatically.

## How rows are matched

A row is kept if **any** of these is true:

| Where | Columns | Rule |
|---|---|---|
| Theme codes | 8, 9 | A code from `themes` matches exactly (case matters) |
| Persons, organizations, all names | 13, 15, 24 | A keyword appears in a single entry (entries are separated by `;`) |
| Article URL | 5 | A keyword appears in the address |
| Page title | 27 (extras) | A keyword appears in the `PAGE_TITLE` value, when present |

Keyword matching:
- Ignores case, and treats punctuation as spaces.
- Matches whole words or phrases only, so `nfl` does not match `inflation`.
- Does not add plurals or other word forms. List each one you want.
- Searches the title as written. Codes such as `&#x2013;` are not decoded.

A match can be a passing mention. An article is missed if the keyword appears only in its body. The same story on two sites is saved as two rows.

## What gets saved

```
data/                              (set by data_dir in config/settings.toml)
  raw_zips/
    <batch stamp>.gkg.csv.zip      backup of the downloaded zip
  matches/<filter version>/
    filters.toml                   the filters used
    <batch stamp>.gkg.tsv.gz       matching rows
    <batch stamp>.meta.toml        batch details
  state/
    heartbeat.toml                 what the recorder is doing now, rewritten about every 15 seconds
    last_batch.txt                 newest finished batch
    missing_batches.txt            batches given up, with the reason (created when needed)
    recorder.pid                   process number of the running copy
  logs/
    recorder.log                   what happened, one line each
    recorder.out.log, recorder.err.log, watchdog.log   (only with the macOS jobs)
```

- **Matching rows** keep all their columns unchanged, including GDELT's tone values. The recorder does not calculate sentiment. Lines with the wrong number of columns are not saved. Empty lines are ignored.
- **If nothing matches**, an empty gzip file and the details file are still saved.
- **Batch details:** `source_file`, `batch_time_utc`, `downloaded_at_utc`, `filter_version`, `total_rows`, `matched_rows`, `malformed_rows` and `md5_verified`.
- **Format check:** an empty file is an error and is retried. A file where every row has the wrong number of columns halts the recorder. If only some rows are wrong, they are counted and the run continues.
- Files are written under a temporary `.part` name and then renamed.

### Filter versions

The version is a short ID made from the whole filter file. **Any edit, including to a comment, creates a new version** with its own output folder. Earlier results are left as they are. The recorder reads the filter file once when it starts, so after an edit, restart it (see "Running by itself").

### Backup cleanup

A backup zip is removed only if its batch stamp is more than seven days old **and** it has been processed with the current filter version. Cleanup happens at the end of each successful cycle. A zip not processed with the current filters stays (for example, a batch that was given up). The code never deletes saved matches.

## Setup

Requires [Julia](https://julialang.org/downloads/). Run all commands from this folder. Both `Project.toml` and `Manifest.toml` (the exact package versions) are in this repository. Install the packages once:

```
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

Version 2 added no packages. The heartbeat uses TOML, which comes with Julia.

## Run it

Needs an internet connection.

```
julia --project=. bin/run.jl          run until you press Control+C
julia --project=. bin/run.jl 120      run for 120 seconds, then stop
julia --project=. bin/run_once.jl     one batch only (the first version)
```

Stop a recorder you started by hand before starting the macOS jobs.

## Settings and filters

`config/settings.toml`:

| Setting | Meaning | Default |
|---|---|---|
| `data_dir` | Where to save everything. Relative to this folder unless absolute | `data` |
| `poll_seconds` | How often to ask GDELT for the latest-file list | 60 |
| `max_catchup_batches` | Most missed batches to fetch after a stop | 672 (7 days) |
| `warn_free_gb` | Log a warning below this much free disk | 10 |
| `stop_free_gb` | Halt below this much free disk | 2 |

The disk limits are placeholders until the real machine's disk is known.

`config/filters.toml`:
- `keywords`: words or phrases
- `themes`: exact GDELT theme codes (currently empty)

**The current keywords are temporary test values.**

## Running by itself (macOS)

```
bash bin/launchd.sh show         print the two job files, install nothing
bash bin/launchd.sh install      create both jobs and start them
bash bin/launchd.sh status       show whether they are loaded, then run one watchdog check
bash bin/launchd.sh uninstall    stop and remove both jobs (saved data and logs are kept)
```

This sets up two per-user background jobs (macOS "LaunchAgents"):

- **Recorder** (`edu.cornell.dsai.gdelt-recorder`): starts at login and is restarted 30 seconds or more after a crash. It runs under `caffeinate -i` so the Mac does not go to idle sleep while it runs.
- **Watchdog** (`edu.cornell.dsai.gdelt-watchdog`): runs `bin/watchdog.jl` every 10 minutes and shows a macOS notification when something needs attention.

The jobs call Julia by the path found when you run `install`. They are not restarted when the recorder halts (exit code 0), only when it crashes (exit code 1).

To apply a changed filter file, restart the recorder: `launchctl kickstart -k gui/$(id -u)/edu.cornell.dsai.gdelt-recorder`.

### Limits of this setup

- **The jobs start when this user logs in, not at power-on.** If the Mac restarts and nobody logs in, nothing runs. Automatic login would fix this. The professor's machine settings are not yet known.
- **Nothing alerts anyone if the whole Mac is off, asleep or offline**, because the watchdog runs on the same Mac. After it is back on, the recorder catches up on its own, up to `max_catchup_batches`.
- **A halted recorder stays stopped** until someone fixes the cause and restarts it. The watchdog notification is how you find out.
- **Notifications can be missed** if nobody is at the Mac.
- A restart loop is limited by `ThrottleInterval` (30 seconds), not stopped.

## Watchdog

```
julia --project=. bin/watchdog.jl          one check; exit code 0 = healthy, 1 = not
julia --project=. bin/watchdog.jl <folder> check another data folder
```

It reads `data/state/heartbeat.toml` and reports a problem when:

- the recorder halted or crashed (and shows the reason),
- the heartbeat is more than 300 seconds old (the recorder is dead or stuck), or
- no batch has been finished for more than 45 minutes (three of GDELT's 15-minute slots). This can mean GDELT is late or the internet is down.

It also prints the newest batch on GDELT, the newest finished batch, how many batches behind the recorder is, the failed-cycle count, free disk space, the counters and the last five warnings or errors from the log. A recorder that was stopped on purpose (Control+C or a finished timed run) counts as healthy. Batches given up are mentioned but do not make it unhealthy.

Environment settings: `STALE_SECONDS`, `NO_BATCH_SECONDS`, `NOTIFY=1`.

## Heartbeat file

`data/state/heartbeat.toml` is rewritten about every 15 seconds, and at each step of a cycle. Fields: `state` (`starting`, `working`, `waiting`, `retrying`, `finished`, `stopped`, `halted` or `crashed`), `time`, `unix`, `pid`, `started`, `uptime_seconds`, `filter_version`, `latest_available`, `latest_done`, `behind_batches`, `last_batch_unix`, `last_cycle_ok_unix`, `failures`, `free_gb`, and a `[counters]` table (`cycles`, `batches_saved`, `batches_repeat`, `batches_given_up`, `rows_total`, `rows_matched`, `rows_malformed`). When the recorder halts or crashes, the file is replaced by a short one holding the state and the reason.

The Bluesky recorder writes its heartbeat as JSON. This one uses TOML so that no new package is needed.

## Tests

```
julia --project=. test/runtests.jl
```

The tests use made-up data and a pretend GDELT, so they do not download anything. They cover filtering, loading the filter file, reading the latest-file list, size and hash checks, retries, saving, repeat runs, an unreadable file format, backup cleanup, working out missing batches, the first run, catching up after a stop, nothing new, the internet going down and coming back, giving up on a missing batch, too many missed batches, a bad hash, a changed file format, conditions that halt, settings, the heartbeat, the one-copy lock, exit codes, `main` and the watchdog. They do not test a real download or the macOS jobs. Warnings and error messages printed during the tests are expected.

## Code layout

| File | Contents |
|---|---|
| `src/GdeltRecorder.jl` | All recorder code |
| `bin/run.jl` | Starts the continuous recorder |
| `bin/run_once.jl` | Processes one batch |
| `bin/watchdog.jl` | Checks the heartbeat |
| `bin/launchd.sh` | Sets up the macOS background jobs |
| `config/filters.toml` | Keywords and theme codes |
| `config/settings.toml` | Data folder, polling, catch-up limit and disk limits |
| `test/runtests.jl` | Tests |
| `docs/superpowers/plans/` | Plans (the first version, and version 2) |

## Testing so far

- **Version 1:** on November 28, 2026, one live run on a Mac saved 12 of 568 rows with no malformed rows, using the temporary keywords, and 33 tests passed. This is a single batch and says little about typical match rates.
- **Version 2:** **not run yet.** It was checked only by a syntax parser. The tests, a live run, the catch-up and the macOS jobs all still have to be tried on a Mac. The Bluesky recorder's version 2 had its tests and live run checked on a Mac, and the same design is reused here.
- **Not yet tried against the real GDELT:** how the download library reports a missing file (the code handles both a thrown error and a returned error page), a real stop and catch-up, and whether older batch files are available under the names the recorder works out.

## Related

The Bluesky data is collected by a separate recorder in the `bluesky-sdk` repository.

## Not built yet

- A command to filter saved files again with new filters
- Going back over earlier batches when the filters change
- Checking older batches against a hash list (GDELT's master file list could do this, but it is large)
- Starting at power-on, and alerts when the whole Mac is off
- A friendlier check that the data folder is on the disk you expect

Translated (non-English) news is not included.

## Open items

- **Explain batch timing.** In the first live run, the batch was stamped 21:45:00 UTC, but the computer's clock recorded the download at 21:34:31 UTC. Check the clock and GDELT's documentation. Until this is explained, do not use the stamp as the time the news became available. Neither time is an article's publication time. The catch-up logic uses only the stamps, never the clock, so this does not affect which batches it fetches.
- Check whether 15-minute batches are fine enough to compare news and market timing
- Choose final keywords, theme codes and matching fields
- Verify the column layout against the GKG codebook (it currently comes from a third-party schema)
- Measure the share of rows that match, including busy weekdays
- Check the Design Basis Memo for data format, package layout and retention rules
- Check GDELT's terms for storing and publishing data
- Confirm the deployment machine's login and power-on behavior, storage and uptime

Do not commit collected data, logs, passwords or access tokens.
