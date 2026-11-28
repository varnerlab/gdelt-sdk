# GDELT Recorder Core Implementation Plan

**Goal:** Process the latest English GKG batch once: download, check, filter, save matches, keep a backup.

**Architecture:** One module with pure functions for filtering and checks, and one network function. A metadata file is written last and marks a batch as complete.

**Tech stack:** Julia; MD5.jl, ZipArchives.jl, CodecZlib.jl; stdlib Dates, SHA, TOML, Downloads, Test.

**Spec:** https://claude.ai/artifact/9zukvyZMvduXYZDDoYKHe1

**Execution:** In one session. Tests run on a Mac with Julia.

## Global constraints
- English GKG only. Matching rows are saved unchanged, gzip compressed.
- Times are UTC. Source batch time and download time are stored separately.
- Backup zips are removed only when older than seven days and processed.
- Saved matching data is never deleted automatically.

## Review focus
- Short keywords inside other words ("nfl" in "inflation") must not match.
- Rows with invalid UTF-8 must not stop a batch.
- A changed file format must fail loudly, not save zero matches.
- A repeated run must not duplicate rows.
- A bad download must not be saved.

## Task 1: Filtering
- [ ] Tests: whole-word matching, theme matching, invalid UTF-8, empty keywords
- [ ] `load_filters(path)`, `row_matches(fields, filters)`, `filter_rows(data, filters)`

## Task 2: Download checks
- [ ] Tests: latest-file list parsing, size and hash check
- [ ] `parse_lastupdate(text)`, `verify_download(bytes, size, md5hex)`

## Task 3: Storage
- [ ] Tests: saved rows unchanged, repeat run skipped, format change fails, backup pruning
- [ ] `process_zip(zipbytes, name, filters, data_dir; downloaded_at)`, `prune_backup(data_dir, filters; now_utc, days)`

## Task 4: One live run
- [ ] `run_once(config_path, data_dir)` and `bin/run_once.jl`
- [ ] Run on the Mac and inspect the output

## Later plan
Scheduled collection, catch-up for missed batches, filtering saved files again, logs, storage limits and warnings, automatic restart.
