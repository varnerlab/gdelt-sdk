# GDELT Recorder

Julia code that collects news records matching our topics from GDELT's Global Knowledge Graph (GKG).

**It processes one batch each time you run it, then exits.** It does not yet collect continuously and is not ready for real data collection.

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

## What one run does

1. **Loads the filters** from `config/filters.toml`. It stops if there are no usable keywords or theme codes.
2. **Copies the filter file** into the output folder for that filter version, if no copy is there yet.
3. **Reads GDELT's [latest-file list](http://data.gdeltproject.org/gdeltv2/lastupdate.txt)** and picks the English GKG file.
4. **Downloads that zip** and records the download time from the computer's clock.
5. **Checks the size and MD5 hash** against the list. On a mismatch, the run stops without saving the zip or any rows.
6. **Saves a backup** of the zip. An existing backup is not overwritten.
7. **Checks for earlier work.** If this batch is already complete for this filter version, it is skipped.
8. **Unzips and filters** the file. The zip must contain exactly one file.
9. **Saves the matching rows** as a gzip file, followed by the batch details. The details file is written last and marks the batch as complete.
10. **Removes eligible old backups** (see below).

If any step fails, the run stops with an error and the later steps do not happen.

### Web request retries

Each of the two web requests (the list and the zip) is tried up to 6 times, with 30 seconds between tries and a 120-second limit per try. Only web request errors are retried. A size or hash mismatch is not. A retry uses the same address. The program reads the latest-file list once per run.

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
data/
  raw_zips/
    <batch stamp>.gkg.csv.zip      backup of the downloaded zip
  matches/<filter version>/
    filters.toml                   the filters used
    <batch stamp>.gkg.tsv.gz       matching rows
    <batch stamp>.meta.toml        batch details
```

- **Matching rows** keep all their columns unchanged, including GDELT's tone values. The recorder does not calculate sentiment. Lines with the wrong number of columns are not saved. Empty lines are ignored.
- **If nothing matches**, an empty gzip file and the details file are still saved.
- **Batch details:** `source_file`, `batch_time_utc`, `downloaded_at_utc`, `filter_version`, `total_rows`, `matched_rows` and `malformed_rows`.
- **Format check:** the run fails if the file has no rows or every row has the wrong number of columns. If only some rows are wrong, they are counted and the run continues.
- Files are written under a temporary `.part` name and then renamed.

### Filter versions

The version is a short ID made from the whole filter file. **Any edit, including to a comment, creates a new version** with its own output folder. Earlier results are left as they are.

### Backup cleanup

A backup zip is removed only if its batch stamp is more than seven days old **and** it has been processed with the current filter version. Cleanup happens only at the end of a successful run (including a skipped one). A zip not processed with the current filters stays. The code never deletes saved matches.

## Setup

Requires [Julia](https://julialang.org/downloads/). Run all commands from this folder. Both `Project.toml` and `Manifest.toml` (the exact package versions) are in this repository. Install the packages once:

```
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

## Run one batch

Needs an internet connection.

```
julia --project=. bin/run_once.jl
```

Example result:

```
(file = "20261128214500.gkg.csv.zip", status = :saved, total = 568, matched = 12, malformed = 0)
```

`status` is `:saved` or `:skipped`. A skipped run still downloads the zip, and shows 0 for all three counts.

## Filters

Edit `config/filters.toml`:
- `keywords`: words or phrases
- `themes`: exact GDELT theme codes (currently empty)

**The current keywords are temporary test values.**

## Tests

```
julia --project=. test/runtests.jl
```

The tests use made-up data and do not download from GDELT. They cover filtering, loading the filter file, reading the latest-file list, size and hash checks, retries, saving, repeat runs, an unreadable file format and backup cleanup. They do not test `run_once` or a real download. Retry warnings during the tests are expected.

## Code layout

| File | Contents |
|---|---|
| `src/GdeltRecorder.jl` | All recorder code |
| `bin/run_once.jl` | Starts one run |
| `config/filters.toml` | Keywords and theme codes |
| `test/runtests.jl` | Tests |
| `docs/superpowers/plans/` | Plan for the first version (written before retries were added) |

## Testing so far

On November 28, 2026, one live run on a Mac saved 12 of 568 rows with no malformed rows, using the temporary keywords. This is a single batch and says little about typical match rates. All 33 tests also passed on that Mac after the retry update. A retry has not yet been seen to recover a real download.

## Related

The Bluesky data is collected by a separate recorder in the `bluesky-sdk` repository.

## Not built yet

- Scheduled, continuous collection
- Catch-up for missed batches
- A command to filter saved files again
- Log files and gap records (messages currently appear only in the terminal)
- Storage limits and low-space warnings
- Automatic restart
- A setting for the data location (it is currently `data/` in this folder)

Translated (non-English) news is not included.

## Open items

- **Explain batch timing.** In the live run, the batch was stamped 21:45:00 UTC, but the computer's clock recorded the download at 21:34:31 UTC. Check the clock and GDELT's documentation. Until this is explained, do not use the stamp as the time the news became available. Neither time is an article's publication time.
- Check whether 15-minute batches are fine enough to compare news and market timing
- Choose final keywords, theme codes and matching fields
- Verify the column layout against the GKG codebook (it currently comes from a third-party schema)
- Measure the share of rows that match, including busy weekdays
- Check the Design Basis Memo for data format, package layout and retention rules
- Check GDELT's terms for storing and publishing data
- Confirm the deployment machine's operating system, storage and uptime

Do not commit collected data, logs, passwords or access tokens.
