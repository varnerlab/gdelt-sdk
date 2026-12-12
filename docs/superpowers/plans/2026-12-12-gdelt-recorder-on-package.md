# The Recorder on the GdeltSDK Package Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the GKG recorder from the single file `src/GdeltRecorder.jl` into the `GdeltSDK` package, in the form of the recorder of `KalshiSDK.jl`, and fix the 18 findings of the Codex review.

**Architecture:** The recorder becomes four files of the package: `src/Filter.jl` (which rows to keep), `src/Storage.jl` (the files of the data folder), `src/Recorder.jl` (the `GdeltRecorder` type and the record loop), and `src/Watchdog.jl` (the heartbeat and the health check). The recorder reads GDELT through `src/Network.jl`: the list of the newest files through `MyGdeltLatestFilesEndpointModel`, and a GKG zip through the address of `MyGdeltGkgFileEndpointModel`. The argument parsing, the printing, and the exit codes move into four scripts under `scripts/`.

**Tech Stack:** Julia 1.10 or later, `HTTP.jl` through `src/Network.jl`, `ZipArchives`, `CodecZlib`, `MD5`, and the standard libraries `SHA`, `TOML`, `Dates`, and `FileWatching` (for `FileWatching.Pidfile.mkpidlock`).

**Spec:** `docs/superpowers/specs/2026-12-12-gdelt-sdk-design.md`, the section "The recorder". The findings are numbered 1 to 18 in `docs/superpowers/reviews/2026-12-12-codex-review.md`. This plan is stage 4 of the section "Order of work".

## Global Constraints

- **The job does not change.** The recorder keeps its settings files (`config/settings.toml`, `config/filters.toml`), the keys of those files, and the layout of its data folder: `raw_zips/`, `matches/<filter version>/<stamp>.gkg.tsv.gz`, `matches/<filter version>/<stamp>.meta.toml`, `matches/<filter version>/filters.toml`, `state/last_batch.txt`, `state/missing_batches.txt`, `state/heartbeat.toml`, `state/recorder.pid`, and `logs/recorder.log`. A data folder that the current recorder wrote is read by the new recorder without a conversion.
- **One documented behavior does not change.** A new filter version does not go back over earlier batches.
- **Reproduce, then fix.** Each Codex finding gets a test that fails on the behavior of the current recorder before the fix is written. A finding that cannot be reproduced is dropped, and the ledger and the final report name it.
- **No network in a test.** A test reads GDELT from the local HTTP server of `test/server.jl`, through a `GdeltClient` whose `data_base_url` is that server.
- **No real waiting in a test.** The recorder holds its `pause`, `clock`, and `free_space` functions as fields, and a test replaces them. The one exception is the test that sends a real signal to a subprocess.
- **Dependencies.** Remove `Downloads` from `Project.toml`. Add `FileWatching` with `Pkg.add`. Never type a UUID by hand.
- **Code conventions.** The conventions of plan 1 (`docs/superpowers/plans/2026-12-12-gdelt-sdk-package.md`, "Global Constraints"): banners and rulers, a full docstring on every type and function, an underscore on every private helper, a declared return type, explicit `if` blocks compared to `true` or `false`, no closure or `do` block where a named function reads as well, a comment that ends in ` -` above each step, a semicolon at the end of each statement.
- **Writing rules for docstrings, comments, log lines, and halt messages.** Use the exact GDELT term. Name the thing at every mention. Never start a sentence with a backticked name. A halt message names the file and the key that the operator must fix.
- **Commits.** One commit per task, on the branch `feature/gdelt-sdk`. Never push. End each commit message with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Review Focus

Each line is pinned by a test in the task named at its end.

1. **Two recorders on one data folder.** A second `record!` or `record_once!` on a data folder that a live recorder holds halts with a message that names the process, and writes no file in the data folder. (Task 2)
2. **A crash between two writes.** A recorder that stops after the gzip of matching rows is written and before the `.meta.toml` file is written finishes the batch on the next start from the backup zip, with no request to GDELT for that zip. (Task 3)
3. **GDELT is unreachable for hours.** No batch is recorded as missing while every request fails without an HTTP status. The recorder catches up when GDELT answers again. (Task 3)
4. **Control+C and `kill` during a download.** The process ends with the `stopped` heartbeat and without the lock, and the exit code is `0`. (Task 5)
5. **A settings file from an operator's typo.** A `poll_seconds` of `0`, a `stop_free_gb` of `nan`, and a `last_batch.txt` with month `13` each halt the recorder with a message that names the file and the key, and each halt writes the `halted` heartbeat. (Tasks 2, 3, 5)

## File Structure

| File | Responsibility |
|---|---|
| `src/Filter.jl` | The `GdeltFilters` type, reading `config/filters.toml`, and the test of one GKG row |
| `src/Storage.jl` | Atomic writes, the backup zip, the gzip of matching rows and its `.meta.toml` file, the pruning of old backups, `state/last_batch.txt`, `state/missing_batches.txt`, the log, and the lock |
| `src/Watchdog.jl` | Writing `state/heartbeat.toml`, and `check_recorder` |
| `src/Recorder.jl` | The `GdeltRecorder`, `GdeltRecorderSettings`, and `GdeltRecorderHalt` types, `connect_recorder`, `record!`, `record_once!`, `stop!` |
| `src/GdeltSDK.jl` | Four more `include` lines and the recorder exports |
| `scripts/record.jl`, `scripts/record_once.jl`, `scripts/watchdog.jl`, `scripts/launchd.sh` | The entry points: arguments, printing, notifications, exit codes |
| `config/settings.toml`, `config/filters.toml` | Unchanged keys; the comments name the new scripts |
| `test/recorder.jl` | The recorder tests, on the new names, plus one test per fix |
| `test/recorder_server.jl` | A pretend GDELT data host on the local HTTP server |
| Deleted | `src/GdeltRecorder.jl`, `bin/run.jl`, `bin/run_once.jl`, `bin/watchdog.jl`, `bin/launchd.sh` |

The include order in `src/GdeltSDK.jl` is `Filter.jl`, `Storage.jl`, `Watchdog.jl`, `Recorder.jl`, after `Network.jl`.

## Public names

```julia
export GdeltRecorder, GdeltRecorderSettings, GdeltFilters, GdeltRecorderHalt
export connect_recorder, record!, record_once!, stop!, check_recorder
```

- `connect_recorder(root::AbstractString; client::GdeltClient = GdeltClient())::GdeltRecorder` reads `config/settings.toml` and `config/filters.toml` under `root`, checks both, and returns a recorder that has made no request and written no file.
- `record!(recorder::GdeltRecorder; duration_seconds::Union{Nothing,Real} = nothing)::GdeltRecorder` takes the lock, records until `stop!` or an interrupt, or for the duration, writes the last heartbeat, and releases the lock.
- `record_once!(recorder::GdeltRecorder)::NamedTuple` takes the lock, records the newest batch, and returns `(file, status, total, matched, malformed)`. The method does not move `state/last_batch.txt`.
- `stop!(recorder::GdeltRecorder)::GdeltRecorder` asks `record!` to return after the batch in progress.
- `check_recorder(data_dir::AbstractString; now_unix::Float64 = time(), stale_seconds::Float64 = 300.0, no_batch_seconds::Float64 = 2700.0)::Tuple{Bool,Vector{String}}` reads `state/heartbeat.toml` and `logs/recorder.log`, and returns whether the recorder is healthy and the lines to print.
- `GdeltRecorderHalt <: Exception`, with the field `reason::String`, is the error that a restart cannot fix. Every other exception that leaves `record!` is a crash.

## Decisions on the findings

The spec decides Codex 10, 12, and 13 and the eight findings under "Fixes". The decisions for the other findings are made here, and each is a `Ruling:` line in the ledger when its task runs.

| Codex | Decision |
|---|---|
| 1 | The recorder downloads through `_http_get` of `src/Network.jl`, which raises a `GdeltError` whose `status` is `nothing` for a transport failure. A `GdeltError` with no status, or with a status of `429` or of `500` and above, ends the cycle with the state `retrying` and never counts toward giving up on a batch. |
| 2 | The lock is `FileWatching.Pidfile.mkpidlock(joinpath(data_dir, "state", "recorder.pid"); wait = false)`, taken by `record!` and by `record_once!`, and released after the last heartbeat is written. |
| 3 | With no `state/last_batch.txt`, the first listing writes a checkpoint that names the slot before the newest batch. The newest batch is then a pending batch like any other: retried, and recorded in `state/missing_batches.txt` when the recorder gives up. |
| 4 | Before a request for a batch, the recorder looks on disk. A batch whose gzip and `.meta.toml` both exist is counted as a repeat. A batch whose backup zip exists and passes its CRC check is processed from the backup. The `_write_atomic` function renames with `Base.Filesystem.rename`, which replaces the destination in one step on Julia 1.10. A line is not appended to `state/missing_batches.txt` when the last line of that file already holds the same text. |
| 5 | A batch is complete when both the gzip and the `.meta.toml` file exist and the `.meta.toml` file parses. The pruning uses the same test. A zip is read, which checks its CRC, before the zip is written as a backup; a backup that fails its CRC check is replaced by the next good download. |
| 6 | Two counters per batch: `not_found` counts consecutive HTTP `404` answers for a batch that is not the newest (limit `2`), and `problems` counts bad zips and bad hashes (limit `8`). Any other answer for the batch resets `not_found`. Both counters are in memory, and a restart clears them. |
| 7 | The pending batches are every slot of the 15-minute grid after the time of the checkpoint, up to the newest listed batch, plus the newest listed batch when its stamp is off the grid. The number of pending batches is computed by arithmetic, and only the names inside the catch-up limit are built. A checkpoint that is later than the newest listed batch logs one warning per run. |
| 8 | Per the spec. A file in `raw_zips/` whose 14 digits are not a date is skipped by the pruning and logged once per run. |
| 9 | The free space and the deadline of a timed run are checked before each batch, not only before each cycle. |
| 10 | Per the spec. The heartbeat also holds `last_saved_unix`, the time of the last batch that was saved or found complete. The watchdog measures "no batch for 45 minutes" from `last_saved_unix`, which a batch that the recorder gave up on does not move. At the start of a run, `last_saved_unix` is read from the previous heartbeat. |
| 11 | The `scripts/record.jl` script calls `Base.exit_on_sigint(false)`, and registers an `atexit` hook that writes the `stopped` heartbeat and releases the lock, so that `kill` ends the recorder the same way. |
| 12 | Per the spec. The watchdog script catches a settings file that does not parse, and reports the file as unhealthy. |
| 13 | Per the spec. The filter file is read once: the version is the hash of the bytes that are archived as `matches/<version>/filters.toml`. The `record_once!` method uses the data folder and the disk limits of the settings. |
| 14 | Only these become a problem with one batch: a size or hash mismatch, a download that is not a zip, a zip that `ZipArchives` refuses, a zip with no entry or more than one, and a file with no rows. Any other exception from the filtering or the storage leaves `record!` as a crash. |
| 15 | The size and the MD5 hash that GDELT lists for a batch are remembered for as long as the batch is pending, so a retry after the list has moved on is still checked. The zip is requested from `client.data_base_url`, not from the address in the list, and a line of the list counts by its file name whatever its scheme. |
| 16, 17 | Per the spec. |
| 18 | The `status` command of `scripts/launchd.sh` exits with the status of the watchdog. The `uninstall` command reports a job that is still loaded. A path is XML-escaped in place of being refused. The two job files are written to a temporary folder and checked with `plutil -lint` before they replace the installed files. The watchdog reads the last 64 KB of the log. A heartbeat whose `unix` is not a number, or whose state is unknown, is unhealthy. |

---

### Task 1: The filters

**Files:**
- Create: `src/Filter.jl`
- Modify: `src/GdeltSDK.jl` (include, export `GdeltFilters`), `test/recorder.jl` (the testsets "filtering" and "filter file" move to the new names)
- Test: `test/recorder.jl`

**Interfaces:**
- Produces: `GdeltFilters` with the fields `keywords::Vector{String}`, `themes::Set{String}`, `version::String`, `source::Vector{UInt8}` (the bytes of the filter file); `_normalize_words(text::AbstractString)::String`; `_load_filters(path::AbstractString)::GdeltFilters` (throws `ArgumentError` with a message that names `path`); `_row_matches(fields::Vector{<:AbstractString}, filters::GdeltFilters)::Bool`; `_filter_rows(data::Vector{UInt8}, filters::GdeltFilters)::NamedTuple` with `matched::Vector{SubString{String}}`, `total::Int`, `malformed::Int`; the constant `_GKG_COLUMN_COUNT = length(GDELT_GKG_COLUMNS)`.

- [ ] **Step 1: Move the two testsets to the new names**, and add these failing tests:
  - Codex 17a: with the keyword `"15"`, the row whose names are `"Other Name,15"` does not match; the row whose names are `"Area 15,40"` matches.
  - Codex 17b: the text `row * "\r\n\r\n" * row * "\r\n"` has `total == 2` and `malformed == 0`, and each matched line holds the bytes of the row, with its `'\r'`.
  - Codex 13: a filter file with `themes = [""]` and no keywords throws; the theme `""` is dropped from a file that has other themes.
  - The UTF-8 test of the review's table: the invalid byte is inside the names field that holds the keyword, the row matches, and the matched line holds the original bytes.
  - `_load_filters` keeps the bytes of the file in `source`, and `version` is the first 12 hex digits of the SHA-256 of `source`.
- [ ] **Step 2: Run** `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: FAIL, `GdeltFilters` not defined.
- [ ] **Step 3: Write `src/Filter.jl`.** A names entry is split at its last comma, and only the part before the comma is searched. A line that holds nothing, or only `'\r'`, is a blank line and is not counted.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Move the recorder's filters into the package`.

### Task 2: The storage and the lock

**Files:**
- Create: `src/Storage.jl`
- Modify: `src/GdeltSDK.jl`, `Project.toml` (add `FileWatching`), `test/recorder.jl` (the testsets "download checks", "storage", "only one copy at a time", and the checkpoint part of "problems that stop the recorder")

**Interfaces:**
- Consumes: `GdeltFilters`, `_filter_rows` (Task 1); `_unzip_single` (`src/Utility.jl`).
- Produces:
  - `GdeltRecorderHalt(reason::String)`, defined in `src/Storage.jl` because the checkpoint and the lock throw it.
  - `_GKG_ZIP_NAME = r"^\d{14}\.gkg\.csv\.zip$"`; `_batch_time(name)::Union{Nothing,DateTime}` (`nothing` for 14 digits that are not a date); `_batch_name(time::DateTime)::String`.
  - `_write_atomic(path, bytes)::Nothing`; `_append_line(path, line)::Nothing`; `_log_line(data_dir, level, message)::Nothing`.
  - `_verify_download(bytes, expected_size::Int, expected_md5::String)::Nothing` (throws `_GdeltBatchProblem`).
  - `_GdeltBatchProblem(name::String, detail::String) <: Exception` and `_GdeltFormatChanged(message::String) <: Exception`, both private.
  - `_is_complete(data_dir, filters, name)::Bool`; `_read_backup(data_dir, name)::Union{Nothing,Vector{UInt8}}` (the bytes of a backup zip that passes its CRC check).
  - `_store_batch!(zipbytes, name, filters, data_dir; downloaded_at::DateTime, md5_verified::Bool = false)::NamedTuple` with `status::Symbol` (`:saved` or `:skipped`), `total`, `matched`, `malformed`.
  - `_prune_backups!(data_dir, filters; now_utc::DateTime, days::Int = 7)::Vector{String}`.
  - `_load_checkpoint(data_dir)::Union{Nothing,String}`; `_save_checkpoint!(data_dir, name)::Nothing`; `_note_missing!(data_dir, text)::Nothing`.
  - `_claim_lock!(data_dir)` returns the lock of `mkpidlock`, or throws `GdeltRecorderHalt`; `_release_lock!(lock)::Nothing`.

- [ ] **Step 1: Move the testsets**, and add these failing tests:
  - Codex 16: `_store_batch!` with no `md5_verified` writes `md5_verified = false`.
  - Codex 5a: with the `.meta.toml` file present and the gzip deleted, `_is_complete` is `false`, `_store_batch!` returns `:saved` and writes the gzip again, and `_prune_backups!` keeps the backup zip. An empty `.meta.toml` file counts as not complete.
  - Codex 5b: a backup zip that starts with `PK` and fails its CRC check is replaced by a good zip of the same name; a zip that fails its CRC check is never written to `raw_zips/`.
  - Codex 8: `_load_checkpoint` on `20261301000000.gkg.csv.zip` throws `GdeltRecorderHalt` whose reason names `state/last_batch.txt`; `_prune_backups!` with that name in `raw_zips/` returns without an error and keeps the file.
  - Codex 4: `_note_missing!` called twice with one text writes one line. The `_write_atomic` function over an existing file replaces the content and leaves no `.part` file.
  - Codex 2 (Review Focus 1): a subprocess takes the lock on a data folder and waits; `_claim_lock!` in the test process throws `GdeltRecorderHalt` that names the process id of the subprocess. After the subprocess is killed, `_claim_lock!` succeeds.
  - Exactly seven days: a backup whose stamp is exactly `days` old is kept; one second older is removed.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `_store_batch!` not defined.
- [ ] **Step 3: Write `src/Storage.jl`.**
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Move the recorder's storage into the package, with a real lock`.

### Task 3: The recorder

**Files:**
- Create: `src/Recorder.jl`, `src/Watchdog.jl` (the heartbeat writer only; `check_recorder` is Task 4), `test/recorder_server.jl`
- Modify: `src/GdeltSDK.jl`, `test/recorder.jl` (every testset from "missing batches" to "ending a run")

**Interfaces:**
- Consumes: Tasks 1 and 2; `GdeltClient`, `GdeltError`, `_http_get(client, request_url)::Vector{UInt8}`, `api`, `build`, `url`, `MyGdeltLatestFilesEndpointModel`, `MyGdeltGkgFileEndpointModel`.
- Produces:
  - `GdeltRecorderSettings` with `data_dir::String`, `poll_seconds::Float64`, `max_catchup_batches::Int`, `warn_free_gb::Float64`, `stop_free_gb::Float64`; `_load_settings(path, root)::GdeltRecorderSettings`.
  - `GdeltRecorder`, a mutable struct with `client`, `root`, `settings`, `filters`, the progress fields of the current `Progress` type plus `last_saved_unix`, `not_found::Dict{String,Int}`, `problems::Dict{String,Int}`, `expected::Dict{String,Tuple{Int,String}}`, `running::Bool`, `stop_requested::Bool`, `lock`, `beat_task::Union{Nothing,Task}`, and the replaceable functions `pause::Function`, `clock::Function`, `free_space::Function`.
  - `connect_recorder`, `record!`, `record_once!`, `stop!` as under "Public names".
  - `_pending_batch_count(last_done, latest)::Int`; `_pending_batches(last_done, latest, limit::Int)::Vector{String}`.
  - `_write_heartbeat!(data_dir, fields::Dict{String,Any})::Nothing` and `_publish_heartbeat!(recorder, state::String)::Nothing` in `src/Watchdog.jl`; `_default_data_dir(root)::String`.
  - The `record!` method writes the `finished`, `stopped`, `halted`, or `crashed` heartbeat and the log line, then rethrows a halt or a crash. The exit code belongs to the script of Task 5.

- [ ] **Step 1: Write `test/recorder_server.jl`**: `FakeGdelt` with the fields of the current test type plus `status::Dict{String,Int}` (an HTTP status to answer for a name) and `drop::Set{String}` (names whose connection is closed with no answer), and `fake_gdelt_server(fake)::Tuple{HTTP.Server,String}`. The helper `run_fake(dir, fake; pauses, catchup, free_space, on_pause)` builds a recorder on a temporary root whose client points at the server, with `retry_wait_seconds = [0.0, 0.0, 0.0]`.
- [ ] **Step 2: Move the testsets**, and add these failing tests:
  - Codex 1 (Review Focus 3): the list answers and the zip's connection is dropped for 10 cycles. No line is written to `state/missing_batches.txt`, the checkpoint does not move, the heartbeat state is `retrying`, and the batch is saved when the server answers again.
  - Codex 3: no checkpoint, the newest zip has a wrong hash, and the list moves to the next slot. Both batches are pending in the next cycle; after the limit, `state/missing_batches.txt` names the first batch.
  - Codex 4 (Review Focus 2): the gzip exists and the `.meta.toml` file does not, the backup zip exists, and the server answers `404` for the zip. The batch is saved, and the server was not asked for the zip.
  - Codex 6: one `503` cycle and then one `404` for an older batch does not give up; the second consecutive `404` does.
  - Codex 7: a checkpoint of `00:07` and a newest batch of `01:00` give the four pending batches `00:15` to `01:00`; `_pending_batch_count` for a checkpoint of 1979 returns the count without building the names, and `_pending_batches` with the limit `2` returns two names.
  - Codex 9: with free space that drops under `stop_free_gb` after the second of five pending batches, the recorder halts before the third. A timed run whose deadline passes during the second batch records no third batch.
  - Codex 10: a zip request that takes 2 seconds, with the heartbeat interval set to `0.2` seconds through the recorder's field, leaves a heartbeat younger than 1 second when the request ends. A give-up does not change `last_saved_unix`.
  - Codex 13 (Review Focus 5): `poll_seconds = 0`, `stop_free_gb = nan`, `warn_free_gb = -1`, and `stop_free_gb = "two"` each make `connect_recorder` throw `GdeltRecorderHalt` whose reason names the key; `max_catchup_batches = 0` becomes `1`.
  - Codex 14: a zip with two entries is a problem with one batch, and the batch is retried. An `ErrorException` thrown by the recorder's `clock` function leaves `record!`, no line is written to `state/missing_batches.txt`, and the heartbeat state is `crashed`.
  - Codex 15: the newest batch fails its hash check, the list moves on, and the same wrong bytes are served again. The batch is still refused.
  - The request-count test of the review's table: the server's `asked` list shows one zip request per cycle for a wrong-hash batch at cycles 1, 2, 7, and 8.
  - `record_once!` holds the lock, uses `settings.data_dir`, halts under `stop_free_gb`, and leaves `state/last_batch.txt` as it was.
  - `stop!` from another task ends `record!` with the `stopped` heartbeat.
- [ ] **Step 3: Run the suite.** Expected: FAIL, `connect_recorder` not defined.
- [ ] **Step 4: Write `src/Watchdog.jl` (the heartbeat writer) and `src/Recorder.jl`.** The background heartbeat task is started by `record!` and stopped in its `finally` block.
- [ ] **Step 5: Run the suite.** Expected: PASS.
- [ ] **Step 6: Commit** `Move the record loop into the package as GdeltRecorder`.

### Task 4: The health check

**Files:**
- Modify: `src/Watchdog.jl`, `src/GdeltSDK.jl`, `test/recorder.jl` (the testset "watchdog")

**Interfaces:**
- Consumes: `_write_heartbeat!` (Task 3).
- Produces: `check_recorder` as under "Public names"; `_recent_problems(data_dir)::Vector{String}`.

- [ ] **Step 1: Move the testset** to `check_recorder`, and add these failing tests:
  - Codex 10: a heartbeat with a fresh `last_batch_unix` and a `last_saved_unix` of 50 minutes ago is unhealthy.
  - Codex 18: a heartbeat with `unix = "bad"` is unhealthy and does not throw; a state that is not one of the eight known states is unhealthy; a log of 1 MB is read from its last 64 KB only (the test writes a warning in the first line and checks that the warning is not reported).
  - A heartbeat of the current recorder, with no `last_saved_unix`, is judged by `last_batch_unix`.
- [ ] **Step 2: Run the suite.** Expected: FAIL.
- [ ] **Step 3: Write `check_recorder`.**
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Move the recorder's health check into the package`.

### Task 5: The scripts, and the removal of the old recorder

**Files:**
- Create: `scripts/record.jl`, `scripts/record_once.jl`, `scripts/watchdog.jl`, `scripts/launchd.sh`
- Delete: `src/GdeltRecorder.jl`, `bin/`
- Modify: `Project.toml` (remove `Downloads`), `config/settings.toml` and `config/filters.toml` (comments only), `test/recorder.jl` (the testset "main"), `test/runtests.jl`

**Interfaces:**
- Consumes: the public names.
- Produces: `main(root::String, arguments::Vector{String})::Int` in `scripts/record.jl` (exit `0` for a finished or stopped run and for a `GdeltRecorderHalt`, `1` for a crash); `main` in `scripts/watchdog.jl` (exit `0` healthy, `1` not).

- [ ] **Step 1: Move the testset "main"** to `scripts/record.jl`, included into a module of the test file, and add these failing tests:
  - Codex 11 (Review Focus 4): a subprocess runs `scripts/record.jl` against the local server, whose zip request waits. The test sends `SIGINT`. The subprocess exits with `0`, the heartbeat state is `stopped`, and the lock is free. The same for `SIGTERM`.
  - Codex 12: with a `finished` heartbeat in `data/` under the root and no `config/settings.toml`, `main` returns `0` and the heartbeat state is `halted`. With a live lock held by a subprocess, `main` returns `0` and the heartbeat of the subprocess is unchanged.
  - The argument `soon` halts with a message that gives the command `julia --project=. --startup-file=no scripts/record.jl 120`.
  - Codex 12: `scripts/watchdog.jl` on a root whose `config/settings.toml` does not parse returns `1` and prints the parse error.
  - Codex 18: `bash scripts/launchd.sh show` from a checkout whose path holds `R&D` prints two job files that pass `plutil -lint` (skipped where `plutil` is absent); `bash scripts/launchd.sh status` exits with `1` when the watchdog reports unhealthy.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `scripts/record.jl` not found.
- [ ] **Step 3: Write the four scripts**, delete `src/GdeltRecorder.jl` and `bin/`, remove `Downloads`.
- [ ] **Step 4: Run the suite.** Expected: PASS, with no test that includes `src/GdeltRecorder.jl`.
- [ ] **Step 5: Run the recorder once against GDELT**: `julia --project=. --startup-file=no scripts/record_once.jl` on a temporary copy of `config/`. Expected: one batch saved, with `md5_verified = true`.
- [ ] **Step 6: Commit** `Move the recorder's entry points to scripts/, and delete the old recorder`.
