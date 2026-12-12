# GdeltSDK.jl Design

Written 2026-12-12. Status: approved 2026-12-12.

## Intent

The `gdelt-sdk` repository holds one program today: a recorder that downloads the English GKG file that GDELT publishes every 15 minutes, keeps the rows that match a keyword filter, and saves those rows. All of the code is in one file, `src/GdeltRecorder.jl`.

This design turns the repository into `GdeltSDK.jl`, a Julia package in the form of `KalshiSDK.jl` (the sibling repository `kalshi-api-sdk`). The package covers every public GDELT source that answers a request today. The recorder becomes one part of the package. A Model Context Protocol (MCP) server sits on top of the package, so that an AI assistant can query GDELT.

The reason is the DSAI-1 project, which compares prediction market prices on Kalshi with news coverage. The team queries Kalshi with `api(client, model)` and gets a `DataFrame`. The team should query GDELT the same way, by hand or through an assistant.

## Goals

1. A user writes the same three steps as in `KalshiSDK.jl`:

   ```julia
   using GdeltSDK
   client = GdeltClient();
   model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
   articles = api(client, model); # a DataFrame, one row per article
   ```

2. One model type for each GDELT endpoint. The section "What counts as an endpoint" defines an endpoint, and the section "Endpoint inventory" lists them.
3. The recorder keeps its behavior and its files on disk, runs on the package's network code, and has the confirmed review findings fixed, each with a test.
4. An MCP server in `gdelt-mcp/` that reads GDELT through the package. Every tool reads; no tool writes anything at GDELT.
5. The structure, syntax, docstrings, and comments of `KalshiSDK.jl`. The section "Code conventions" lists them.

## Non-goals

- Google BigQuery. BigQuery needs a Google Cloud account and a different client.
- The GEO 2.0 API. The address `https://api.gdeltproject.org/api/v2/geo/geo` returned HTTP `404` on 2026-12-12.
- Output formats that are made for a browser: HTML, RSS, JSONP, and JSONFeed. The package requests JSON from the query APIs.
- A tool that filters saved GKG batches again with new filters.
- Any change to what the recorder saves or where it saves it. A data folder written by the current recorder stays valid.

## Anti-goals

These would make the package a failure even if every test passed.

- Sending GDELT more than one request every 5 seconds on the host `api.gdeltproject.org`. GDELT answers HTTP `429` above that rate, and asks high-traffic users to stop.
- An `api(...)` call that downloads gigabytes without the caller asking for that amount.
- A test that needs the network.
- A column name that the GDELT codebooks do not give.

## Constraints

- **No credentials.** GDELT needs no key. The client holds the two hosts, a user agent, a timeout, and the pacing interval.
- **The review.** The Codex review of the current recorder is saved in `docs/superpowers/reviews/2026-12-12-codex-review.md`.
- **Two hosts.** The query APIs are on `https://api.gdeltproject.org`. The files are on `data.gdeltproject.org`, which redirects `http` to `https`. The file lists that GDELT publishes still name `http://` addresses.
- **File sizes, measured 2026-12-12.** One 15-minute English GKG zip is about 3 MB. The GDELT 2.0 master file list is 130 MB, and the Global Entity Graph file list is 95 MB.
- **Julia 1.10 or later**, tested in CI on Julia `1.10` and `1`, on Linux and macOS, like `KalshiSDK.jl`.
- **The package UUID comes from `UUIDs.uuid4()`**, run once. The UUID is never typed by hand.
- **The 162 tests of the current recorder pass today** on Julia 1.12.7. They keep passing after the move, except where a test asserted a behavior that a fix changes; each such test is listed in the commit that changes it.

## Approaches

The query APIs map onto the Kalshi pattern with no choice to make: a model holds the query, `url(client, model)` builds the address, and `api(client, model)` returns the table.

The file datasets needed a choice, because one file is megabytes and one file list can be 130 MB.

| Approach | What `api` does | Trade-off |
|---|---|---|
| A. Two models per dataset | A file-list model returns a table of files (time, URL, and the size and MD5 where GDELT gives them). A file model downloads one file, named by its time stamp, and returns its rows. | Every call has a known, bounded size. Reading a day of 15-minute files takes a loop of 96 calls. |
| B. One model per dataset, with a date range | Downloads every file in the range and merges the rows. | Shorter to call. One call can download gigabytes without saying so. |
| C. Save files to disk only | Returns the path of the saved file. | The MCP server needs this for downloads. Without A, the caller parses every file. |

**Chosen: A**, plus a `download(client, model, directory)` verb from C that saves the raw file of any file model and returns its path. The user described outcomes (full coverage, one model per endpoint, an MCP server) and left the method to the builder, so this choice is the builder's call and not the user's decision.

## What counts as an endpoint

GDELT publishes no operation list like Kalshi's OpenAPI file. This design uses one rule: **an endpoint is one URL pattern that returns one table shape.** Each endpoint gets one model.

- A query API with several modes is several endpoints, one for each mode, because each mode returns a different table.
- A file dataset is two kinds of endpoint: its file list, and its data file.
- Two files of one dataset that share a table shape are one endpoint, with a field that picks the file. The English and the translated GKG files share a shape, so one model has a `translated::Bool` field.
- A lookup table, such as the list of GKG themes, is one endpoint.

## Endpoint inventory

Each row was requested on 2026-12-12. "Publishing" means that a file dated 2026-12-11 or 2026-12-12 exists. The builder confirms each row again while capturing test fixtures, and applies the inclusion rule at the end of this section.

### Query APIs on `api.gdeltproject.org`

| API | Path | Modes, one model each | Status |
|---|---|---|---|
| DOC 2.0 | `/api/v2/doc/doc` | `ArtList`, `ArtGallery`, `ImageCollage`, `ImageCollageInfo`, `ImageGallery`, `ImageCollageShare`, `TimelineVol`, `TimelineVolRaw`, `TimelineVolInfo`, `TimelineTone`, `TimelineLang`, `TimelineSourceCountry`, `ToneChart`, `WordCloudImageTags`, `WordCloudImageWebTags` (15) | Answers |
| Context 2.0 | `/api/v2/context/context` | `ArtList` (1) | Answers |
| TV 2.0 | `/api/v2/tv/tv` | `ClipGallery`, `ShowChart`, `StationChart`, `StationDetails`, `TimelineVol`, `TimelineVolHeatmap`, `TimelineVolStream`, `TimelineVolNorm`, `TrendingTopics`, `WordCloud` (10) | Answers. The four stations checked (CNN, Fox News, MSNBC, BBC News) end on 2024-10-10. |
| TV AI | `/api/v2/tvai/tvai` | The modes that the TV AI documentation lists. The builder reads that list; this design has not. | Answers |
| GKG GeoJSON 1.0 | `/api/v1/gkg_geojson` | One | Answers |

The parameters of each API come from its documentation post on `blog.gdeltproject.org`: `gdelt-doc-2-0-api-debuts`, `announcing-the-gdelt-context-2-0-api`, and `gdelt-2-0-television-api-debuts`. A model has a field for each parameter that applies to its mode. For example, `maxrecords` applies to the DOC 2.0 `ArtList` and image modes only, and `timelinesmooth` applies to the timeline modes only. The `format` parameter is not a field; the package sets it.

### GDELT 2.0 and 1.0 file feeds on `data.gdeltproject.org`

| Endpoint | Address | Published |
|---|---|---|
| 2.0 latest files | `gdeltv2/lastupdate.txt`, `gdeltv2/lastupdate-translation.txt` | Every 15 minutes |
| 2.0 master file list | `gdeltv2/masterfilelist.txt`, `gdeltv2/masterfilelist-translation.txt` | 130 MB and 143 MB |
| 2.0 events file | `gdeltv2/<stamp>.export.CSV.zip`, and `.translation.export.CSV.zip` | Every 15 minutes |
| 2.0 mentions file | `gdeltv2/<stamp>.mentions.CSV.zip`, and the translated file | Every 15 minutes |
| 2.0 GKG file | `gdeltv2/<stamp>.gkg.csv.zip`, and the translated file | Every 15 minutes |
| 1.0 events file list | `events/md5sums`, `events/filesizes` | Daily |
| 1.0 events file | `events/<name>.export.CSV.zip`, and the yearly and monthly files before April 2013 | Daily |
| 1.0 GKG file list | `gkg/md5sums`, `gkg/filesizes` | Daily |
| 1.0 GKG file | `gkg/<date>.gkg.csv.zip` | Daily |
| 1.0 GKG counts file | `gkg/<date>.gkgcounts.csv.zip` | Daily |

The file `events/GDELT.MASTERREDUCEDV2.1979-2013.zip` is 1.1 GB. The `download(...)` verb saves that file. The `api(...)` method refuses that file, with an error that says to use `download(...)`.

### Other datasets on `data.gdeltproject.org`

| Dataset | Address | File list | Status |
|---|---|---|---|
| Global Quotation Graph | `gdeltv3/gqg/<stamp>.gqg.json.gz` | None; a file is named by its minute | Publishing |
| Global Embedded Metadata Graph | `gdeltv3/gemg/<stamp>.gemg.json.gz` | None | Publishing |
| Global Relationship Graph | `gdeltv3/grg/<stamp>.grg.vcn.json.gz` | None | Publishing |
| Global Difference Graph | `gdeltv3/gdg/<stamp>.gdg.v3.json.gz` | None | Publishing |
| Global Frontpage Graph | `gdeltv3/gfg/alpha/<stamp>.LINKS.TXT.gz` | `gdeltv3/gfg/alpha/lastupdate.txt` | Publishing, hourly |
| Global Geographic Graph | `gdeltv3/ggg/<date>.ggg.v1.english.json.gz` | `gdeltv3/ggg/MASTERFILELIST.TXT` | Publishing, daily |
| Web NGrams | `gdeltv3/web/ngrams/<stamp>.1gram.txt.gz`, `.2gram.txt.gz`, `.chargram.txt.gz` | `LASTUPDATE.TXT` and `MASTERFILELIST.TXT` in the same folder | Publishing, every 15 minutes |
| Global Entity Graph | `gdeltv3/geg_gcnlapi/<stamp>.geg-gcnlapi.json.gz` | `gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT` (95 MB) | Newest file is dated 2026-11-07 |
| Television NGrams | `gdeltv3/iatv/ngrams/<date>.<station>.1gram.txt.gz`, `.2gram.txt.gz` | `gdeltv3/iatv/ngrams/FILELIST-<station>.TXT` | File list last changed 2024-10-10 |
| Visual GKG | `gdeltv2_cloudvision/<stamp>.imagetags.csv.gz` | `gdeltv2_cloudvision/lastupdate.txt` | Newest file is dated 2022-02-22 |

### Lookup tables

The package covers six lookup tables: `LOOKUP-GKGTHEMES.TXT`, `LOOKUP-COUNTRIES.TXT`, `LOOKUP-LANGUAGES.TXT`, `LOOKUP-IMAGETAGS.TXT`, and `LOOKUP-IMAGEWEBTAGS.TXT` in the folder `api/v2/guides/`, and `documentation/GCAM-MASTER-CODEBOOK.TXT`. All six answer.

### Not resolved, and the inclusion rule

These returned `404` at the addresses tried, or were not tried: Web NGrams 3.0 (`gdeltv3/webngrams/`), the GDELT Article List (`gdeltv3/gal/`), the Visual Global Entity Graph 2.0 (`gdeltv3/iatv/vgegv2/`), the television advertising inventory files, and the radio news ngrams.

**Inclusion rule.** The builder reads the announcement post of each dataset named on `https://www.gdeltproject.org/data.html` and requests its files. A dataset is in the package when a file of it answers HTTP `200`. A dataset that stopped publishing but still serves its files is in, and its docstring gives the date of its newest file. A dataset whose files do not answer is out, and the README lists it under "Not covered" with the address tried and the date.

## The package

### Layout

```
Project.toml                 name, uuid, deps, compat, the Test target
src/GdeltSDK.jl              imports, includes, exports; nothing else
src/Types.jl                 the client, the errors, the abstract hierarchy, one model per endpoint
src/Utility.jl               shared parsers: time stamps, tab-separated rows, JSON lines
src/Factory.jl               build(...) and url(...) for each model
src/Handler.jl               process_*_response_dataframe, one per table shape
src/Network.jl               api(...), download(...), the pacing, the retries, the HTTP calls
src/Filter.jl                the recorder's row matching
src/Storage.jl               the recorder's files: backups, matches, checkpoint, lock
src/Recorder.jl              the recorder
src/Watchdog.jl              reading a heartbeat and judging the recorder's health
scripts/                     record.jl, record_once.jl, watchdog.jl, launchd.sh, capture_fixtures.jl, smoke.jl
gdelt-mcp/                   the MCP server
config/                      filters.toml, settings.toml (unchanged)
test/                        runtests.jl, fixtures/, operations.jl, mcp.jl
docs/                        Documenter: make.jl, src/
.github/workflows/           CI.yml, Docs.yml
.mcp.json, .codex/config.toml
```

The `bin/` folder becomes `scripts/`, as in `KalshiSDK.jl`. The scripts load the package with `using GdeltSDK` and stop including the source file.

### The client

The `GdeltClient` type holds `api_base_url`, `data_base_url`, `user_agent`, `timeout_seconds`, and `min_interval_seconds` (default `5.0`). The `GdeltClient()` constructor returns a client with the defaults. A keyword constructor overrides any default, which is how the tests point the client at a server on the local machine.

### The type hierarchy

```
AbstractGdeltEndpointModel
├── AbstractGdeltQueryEndpointModel          the query APIs
│   ├── AbstractGdeltDocEndpointModel
│   ├── AbstractGdeltContextEndpointModel
│   ├── AbstractGdeltTelevisionEndpointModel     TV 2.0 and TV AI
│   └── AbstractGdeltGeoEndpointModel            GKG GeoJSON 1.0
├── AbstractGdeltFileListEndpointModel       a table of files
├── AbstractGdeltFileEndpointModel           the rows of one file
│   ├── AbstractGdeltEventsFileEndpointModel     GDELT 1.0 and 2.0 events, mentions, GKG
│   └── AbstractGdeltGraphFileEndpointModel      the other datasets
└── AbstractGdeltLookupEndpointModel         the lookup tables
```

Models are named `MyGdelt<Source><What>EndpointModel`, e.g. `MyGdeltDocTimelineToneEndpointModel` and `MyGdeltGkgFileEndpointModel`. Each model is a `mutable struct` with an empty constructor, required fields typed directly, and optional fields typed `Union{Nothing,T}`, as in `KalshiSDK.jl`.

### The verbs

- The `build(model::Type{T}, data::NamedTuple) -> T` method fills in the fields and checks every value: an unknown key, a wrong type, a time stamp that is not 14 digits, a `timespan` that GDELT does not accept. The error names the model, the key, and the accepted values.
- The `url(client, model) -> String` method returns the address of the request.
- The `api(client, model; handler = <default>) -> DataFrame` method makes the request and returns the table. For a file model, the `api` method downloads the file, unpacks it in memory, and returns its rows.
- The `download(client, model, directory) -> String` method is defined for file and file-list models. The method saves the file as GDELT serves it and returns the path.

### Tables

- **Query APIs.** One row per article, clip, time step, or bin, with the keys of GDELT's JSON as columns. Date columns are parsed to `DateTime`.
- **Events, mentions, and GKG files.** The column names come from the GDELT codebooks (`documentation/GDELT-Event_Codebook-V2.0.pdf` and `documentation/GDELT-Global_Knowledge_Graph_Codebook-V2.1.pdf`, and the 1.0 codebooks for the 1.0 files). Numeric columns are parsed to numbers. A GKG column that holds a delimited list, such as the themes, stays as the text GDELT wrote.
- **JSON-lines datasets.** One row per line, with the top-level keys as columns. A nested value stays nested.
- **File lists.** The columns are `time`, `url`, `name`, and, where GDELT gives them, `size` and `md5`.

### Large file lists

The file-list models of the GDELT 2.0 master list and the Global Entity Graph take an optional `start` and `stop` time. The `api` method reads the list as a stream and keeps the rows in that window, so that a 130 MB list never becomes a 130 MB string in memory. With neither time set, the `api` method returns the whole list.

### Pacing, retries, and errors

- Before each request to the API host, the package waits until `min_interval_seconds` have passed since the last request to that host. Requests to the data host are not paced.
- The pacing is per Julia process and per host: the time of the last request is kept in the module, keyed by host, so two clients in one session share one clock. Two processes on one machine, e.g. the MCP server and a REPL session, are not coordinated; the retry of an HTTP `429` covers a collision between them, and the README says so.
- The `GdeltClient` constructor refuses a `min_interval_seconds` below `5.0` when `api_base_url` is `https://api.gdeltproject.org`. Any other host, e.g. the local server of the tests, takes any interval, including `0`.
- An HTTP `429` is retried after a wait, up to three times. A server error (`500` and above) and a transport failure are retried the same way. Any other status is not retried.
- A failure raises `GdeltError`, which holds the status, the address, and the start of the response body. A transport failure and an HTTP status are told apart by the error of the HTTP library and never by a status of `0`. (The current recorder gets this wrong; see "Fixes".)
- The package uses `HTTP.jl` for every request, as `KalshiSDK.jl` does, in place of the `Downloads` standard library that the current recorder uses.

## The recorder

The recorder keeps its job, its settings files, and the layout of its data folder. It moves into `src/Filter.jl`, `src/Storage.jl`, `src/Recorder.jl`, and `src/Watchdog.jl`, and it reads GDELT through `src/Network.jl` and the GDELT 2.0 latest-files model.

### Public names

```julia
recorder = connect_recorder(root);              # reads config/settings.toml and config/filters.toml
record!(recorder; duration_seconds = nothing);  # runs until interrupted, or for the duration
record_once!(recorder);                         # the newest batch only
healthy, lines = check_recorder(data_dir);      # what scripts/watchdog.jl prints
```

The name `GdeltRecorder` moves from the module to the recorder type, as `KalshiRecorder` is the recorder type in `KalshiSDK.jl`. The exit codes and the argument parsing move into `scripts/record.jl`.

### Fixes

The review by Codex produced 18 findings, numbered 1 to 18 in `docs/superpowers/reviews/2026-12-12-codex-review.md`. The builder reproduces each finding with a failing test before fixing it. A finding that cannot be reproduced is dropped and named in the final report. These eight are reproduced or confirmed by reading, with the Codex number in parentheses:

1. (Codex 1) A transport failure, e.g. a failed DNS lookup, is classified as an HTTP status of `0`, is not retried within the request, and counts toward giving up on a valid batch.
2. (Codex 3) With no `last_batch.txt`, a newest batch that fails is skipped without a record once GDELT publishes the next batch.
3. (Codex 11) Control+C ends `bin/run.jl` without running the clean-stop code, because a Julia script exits on SIGINT. The script calls `Base.exit_on_sigint(false)`, and a test sends a real signal to a subprocess.
4. (Codex 2) The one-copy lock has a race between two starts, and `bin/run_once.jl` skips the lock. The lock becomes `FileWatching.Pidfile.mkpidlock`, from the Julia standard library, held by every writer.
5. (Codex 5) A batch counts as complete when its `.meta.toml` exists, even when its gzip of matching rows is missing, and its backup zip is then deleted after seven days. Complete means that both files exist.
6. (Codex 8) A `last_batch.txt` that holds 14 digits that are not a date, e.g. month `13`, crashes the recorder on every restart. The date is checked when the file is read, and a bad one halts with the message that names the file.
7. (Codex 16) The `process_zip` function writes `md5_verified = true` unless told otherwise. The default becomes `false`.
8. (Codex 17) A keyword that is a number matches the character offset in a names entry such as `Other Name,15`. A file with blank lines that end in a carriage return counts those lines as malformed.

The other ten findings (Codex 4, 6, 7, 9, 10, 12, 13, 14, 15, and 18) are handled by the same reproduce-then-fix rule. Three of them have a fix that is a choice, and the choices are made here:

- **The heartbeat stops during a long download (Codex 10).** The recorder starts a background task that rewrites the heartbeat every 15 seconds for as long as `record!` runs. The task lives in `src/Recorder.jl`. The network code in `src/Network.jl` knows nothing about heartbeats.
- **A failed start leaves an old heartbeat in place (Codex 12).** A heartbeat with the state `stopped` or `finished` stays healthy at any age, as the README says. The fix is at the start: a recorder that halts before it has read its settings writes the `halted` heartbeat to the default data folder, `data/` under the repository root, which is the folder the watchdog reads by default. A recorder that halts because another copy holds the lock prints the reason and does not write a heartbeat, because the heartbeat belongs to the other copy.
- **A settings value disables a safeguard (Codex 13).** A `poll_seconds` below `1`, and a `warn_free_gb` or `stop_free_gb` that is negative or not a finite number, halt the recorder with a message that names the key. A `max_catchup_batches` below `1` is still raised to `1`, which a current test asserts. A filter file whose themes are all empty strings is rejected like a file with no themes.

The findings about `launchd.sh` (Codex 18) are fixed where a test or `plutil -lint` can show the fix.

One documented behavior does not change: a new filter version does not go back over earlier batches.

## The MCP server

The server is in `gdelt-mcp/`, started by `julia --startup-file=no --project=. gdelt-mcp/server.jl`, and registered in `.mcp.json` for Claude Code and `.codex/config.toml` for Codex. Its protocol code (the server loop, the tool and server models, the paging of long results) is copied from `kalshi-mcp/src/` and renamed; the two servers do not share a package.

| Area | Tools | What they do |
|---|---|---|
| News | `search_articles`, `get_coverage_timeline`, `get_tone_timeline`, `get_tone_chart`, `search_sentences` | DOC 2.0 article lists and timelines, and Context 2.0 sentences |
| Television | `search_television`, `list_television_stations` | TV 2.0 clips and the station list |
| Files | `get_latest_files`, `get_events`, `get_mentions`, `get_gkg` | The newest GDELT 2.0 files, and the rows of one file |
| Lookup | `search_themes` | Finds GKG theme codes by a word |
| Download | `download_data` | Saves the table of any endpoint to a CSV file in `gdelt-mcp/downloads/` and returns the path and the first 5 rows |
| Every endpoint | `list_endpoints`, `describe_endpoint`, `read_endpoint` | Find, describe, and call any endpoint of the package |

- The server reads the list of endpoints from the package when it starts, so a model added to the package is offered with no change to the server.
- Every tool call runs in the one server process, so the server keeps the 5-second pacing across tool calls.
- A long table comes back in blocks of at most 300 rows, as in the Kalshi server.
- The server has no write tool and no credentials.

## Tests

- **Offline.** The `scripts/capture_fixtures.jl` script requests each endpoint once from GDELT, paced, and saves a trimmed response in `test/fixtures/`. The tests start an HTTP server on the local machine that serves those fixtures, and point a `GdeltClient` at it.
- **Every model.** A reflection test finds every exported endpoint model and checks that the model has a docstring, a `build` method, a `url` method, a default handler, and a fixture, and that `api` returns a `DataFrame` with the documented columns.
- **The client.** Pacing, the `429` retry, and the split between a transport failure and an HTTP status, each against the local server.
- **The recorder.** The 162 current tests, moved to the new names, plus one test for each fix.
- **The MCP server.** Each tool against the local server, as `test/mcp.jl` does in `kalshi-api-sdk`.
- **Live, by hand.** The `scripts/smoke.jl` script calls every endpoint against GDELT, paced. The script is not part of `Pkg.test()`.

## Code conventions

These are the conventions of `KalshiSDK.jl`. The builder reads `src/Recorder.jl`, `src/Utility.jl`, and the top of `src/Types.jl` in `kalshi-api-sdk` before writing code.

- A banner at the top of each file that says what the file holds.
- Rulers that separate the types, the private methods, and the public methods.
- A docstring on every type and every function: the signature, what it does, the fields or the arguments, and what it returns.
- Private helpers start with an underscore. Every function declares its return type.
- Explicit `if` blocks. No `x || return`, no `cond && action`, no ternary chains, no closures or `do` blocks where a named function reads as well.
- A comment that ends in ` -` above each step.
- Docs follow the user's writing rules: exact terms, no vague referents, no sentence that starts with a backticked name.

## Docs and CI

- `README.md`: install, the three steps, the endpoint list by area, the recorder, the MCP server, "Not covered", and the project section of the current README.
- `docs/`: a Documenter site with a getting-started page, one page per area of endpoints, and API pages for the client, the verbs, the recorder, and the types.
- `.github/workflows/CI.yml` and `Docs.yml`, copied from `kalshi-api-sdk`.

## Order of work

All work is on the branch `feature/gdelt-sdk`. Each stage ends with passing tests and one commit. Nothing is pushed without the user's go-ahead.

1. The package skeleton, the client, the network code, and the DOC 2.0 models. This stage proves the pattern.
2. The other query APIs.
3. The file feeds, the other datasets, and the lookup tables.
4. The recorder, moved onto the package, with the fixes.
5. The MCP server.
6. The README, the Documenter site, and CI.

## Left to the builder

- The exact fields of each model, from the documentation post of its API and a captured response.
- The modes of the TV AI API.
- Whether a mode that returns the same JSON as another mode, e.g. DOC 2.0 `ArtGallery` and `ArtList`, shares a handler. Each mode still gets a model.
- The split of `src/Types.jl` and `src/Factory.jl` into several files if either passes about 3,000 lines.
- The names of the MCP tools beyond the ones in the table, and the wording of the server's instructions.
- The lower bounds in `[compat]`, set to the versions the tests ran with.
