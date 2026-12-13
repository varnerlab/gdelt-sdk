# GdeltSDK.jl

Search news coverage, read television captions, and download event and article records from the Global Database of Events, Language, and Tone (GDELT) in Julia. Each endpoint has a model that specifies what to request. By default, the `api(...)` function returns the result as a DataFrame. GDELT requires no account or API key.

## Install

With Julia 1.10 or later, install the dependencies from the repository folder containing `Project.toml`.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate()'
```

## Three steps

Start Julia in the same folder with `julia --project=. --startup-file=no -i -e 'using GdeltSDK'`. To list the newest English-language GDELT 2.0 files, create a client, build the file-list model, and request the table.

```julia
client = GdeltClient();
model = build(MyGdeltLatestFilesEndpointModel);
files = api(client, model)
```

On December 12, 2026, at 23:00 UTC, the original English inventory returned three rows, one each for events, mentions, and the Global Knowledge Graph (GKG). The columns were `time`, `url`, `name`, `size`, and `md5`. The inventory changes as GDELT publishes new batches. To read the GKG file from the December 12 batch, specify its 14-digit UTC stamp.

```julia
using DataFrames: metadata

batch = build(MyGdeltGkgFileEndpointModel, (stamp = "20261212230000",));
articles = api(client, batch);
size(articles), metadata(articles, "malformed_rows")
```

The 23:00 UTC batch yielded 536 article records with 27 columns and zero rows skipped for an incorrect field count. Each record gives the article's URL and fields such as people, themes, and tone. To inspect the archive address, call `url(client, batch)`. To save the original ZIP in the current folder, call `download(client, batch, ".")`.

## The endpoints

The package has 80 endpoint models. A model selects a query mode, a file inventory, a dataset file type, or a lookup table.

| Area | What you can read | Models |
|---|---|---:|
| DOC 2.0 | News articles, images, coverage over time, and tone | 13 |
| Context 2.0 | A matching sentence and its surrounding text for each article | 1 |
| TV 2.0 and TV AI | Television clips, stations, coverage over time, and words in captions, speech, or on-screen text | 25 |
| GKG GeoJSON 1.0 | Coordinates of places mentioned in news articles | 1 |
| File lists | Latest batches and inventories of archived files | 13 |
| Files | Event, mention, and GKG records (six file models across GDELT 1.0 and 2.0), plus graphs, article lists, and n-grams (15 file models) | 21 |
| Lookup tables | Countries, languages, themes, image tags, web tags, and the Global Content Analysis Measures codebook | 6 |

Four DOC 2.0 modes returned no rows for recent news in the December 12, 2026 checks. The modes `ImageCollage`, `ImageCollageInfo`, `WordCloudImageTags`, and `WordCloudImageWebTags` use the Visual GKG, whose newest file was dated February 22, 2022. GDELT documents historical DOC searches starting in January 2017. When the requested window exceeds three months, modes other than timelines search its final three months. [GDELT's DOC 2.0 search windows](https://blog.gdeltproject.org/doc-2-0-updates-1-5-year-searching-and-updated-mobile-interface/)

## The request limit of GDELT

On December 12, 2026, with one request about every five minutes, `api.gdeltproject.org` returned HTTP 429 (too many requests) 43 times and HTTP 200 (success) 24 times. In a separate check that day, all 40 endpoint models that read from `data.gdeltproject.org` returned rows.

By default, the client spaces requests to the query host at least five seconds apart. Clients in one Julia process share that clock. A separate process, such as an AI assistant's server, keeps its own clock. After a 429, the default waits before successive retries are 15, 30, and 60 seconds. If the last request also returns 429, the client raises a `GdeltError` with that status.

## The recorder

The recorder saves the rows of each English GKG batch that match a keyword or theme in `config/filters.toml`. In the data folder selected by `config/settings.toml` (default `data/`), the recorder keeps the matching rows as compressed tab-separated text, the filter version and batch counts, and backups of the original ZIP files.

Run the recorder commands from the repository folder.

```bash
# Record continuously until you press Control+C.
julia --project=. --startup-file=no scripts/record.jl

# Process the newest batch once.
julia --project=. --startup-file=no scripts/record_once.jl

# Check the recorder's heartbeat.
julia --project=. --startup-file=no scripts/watchdog.jl
```

The scripts moved from `bin/` to `scripts/`, so if you installed the old macOS background jobs, run `bash scripts/launchd.sh install` again to replace both jobs. The same command installs the recorder and watchdog for the first time. [Recorder settings, catch-up, and recovery](./docs/src/recorder.md)

## AI assistant

The Model Context Protocol (MCP) server gives Claude Code and Codex 16 tools for reading GDELT, including article searches, television queries, and CSV downloads. For example, ask “Which GDELT files are the newest, and which news sources appear in the first 20 records of the newest GKG file?” [Setup and tool list](gdelt-mcp/README.md)

## Not covered

The SDK omits Google BigQuery and browser output formats, including the HTML-only DOC modes `ArtGallery` and `ImageGallery`. Three sources returned HTTP 404 at the addresses checked on December 12, 2026.

| Source | Address checked |
|---|---|
| GEO 2.0 | `https://api.gdeltproject.org/api/v2/geo/geo` |
| Visual Global Entity Graph 2.0 | `https://data.gdeltproject.org/gdeltv3/iatv/vgegv2/20200601.txt` |
| Television advertising inventory | `https://data.gdeltproject.org/gdeltv3/iatv/aif/20200601.captime.txt` |

The package also omits the television n-grams of machine transcripts and on-screen text and the 2018–2019 Global Frontpage Graph linguistic n-grams. [Dataset addresses and checks](docs/superpowers/plans/2026-12-12-not-covered.md)

## Layout

| Folder | Contents |
|---|---|
| `src/` | Julia package, including the endpoint models, response handlers, and recorder |
| `config/` | Recorder settings and filters |
| `scripts/` | Recorder commands and maintenance scripts |
| `gdelt-mcp/` | MCP server and assistant setup |
| `test/` | Tests and sample GDELT responses |

## Tests

Run the package, recorder, and MCP server tests from the repository folder. The tests use saved responses and local servers.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'
```

## Documentation

The manual includes a getting started guide, an operating guide for the recorder, and a reference for all 80 endpoint models. [Manual contents](./docs/src/index.md) · [Getting started](./docs/src/getting_started.md)

To build the searchable HTML manual from this checkout, run both commands from the repository folder. Then open `index.html` in the documentation project’s `build` directory.

```bash
julia --project=docs -e 'using Pkg; Pkg.develop(PackageSpec(path=pwd())); Pkg.instantiate()'
julia --project=docs docs/make.jl
```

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
