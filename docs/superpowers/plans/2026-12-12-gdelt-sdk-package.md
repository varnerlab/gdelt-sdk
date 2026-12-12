# GdeltSDK.jl Package Implementation Plan (plan 1 of 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the `GdeltSDK` package: the client, the network code, and one endpoint model for each GDELT query API mode, file feed, dataset, and lookup table, so that `api(client, model)` returns a `DataFrame`.

**Architecture:** The package follows `KalshiSDK.jl` in the sibling repository `/Users/jdv27/Desktop/julia_work/kalshi-api-sdk`. A model type holds one request, `build(...)` fills and checks the model, `url(...)` builds the address, and `api(...)` makes the request and hands the response body to a handler that returns a `DataFrame`. The tests run against an HTTP server on the local machine that serves saved GDELT responses.

**Tech Stack:** Julia 1.10 or later; `HTTP.jl`, `JSON.jl`, `DataFrames.jl`, `CodecZlib.jl`, `ZipArchives.jl`, `MD5.jl`; the standard libraries `Dates`, `TOML`, `SHA`, `Downloads`, and `Test`.

**Spec:** `docs/superpowers/specs/2026-12-12-gdelt-sdk-design.md`. This plan covers stages 1 to 3 of the section "Order of work". Plan 2 moves the recorder onto the package, plan 3 builds the MCP server, and plan 4 writes the README, the Documenter site, and CI. Each of those plans is written when its stage starts, because it uses the names that this plan produces.

## Global Constraints

- **Julia.** The `[compat]` entry is `julia = "1.10"`.
- **UUID.** Run `julia -e 'using UUIDs; print(uuid4())'` once and paste the output into `Project.toml`. Never type a UUID by hand. Add each dependency with `Pkg.add`, which writes the UUID of the dependency.
- **No network in a test.** Only `scripts/capture_fixtures.jl` and `scripts/smoke.jl` call GDELT.
- **Pacing.** A request to `https://api.gdeltproject.org` waits until `5.0` seconds have passed since the last request to that host in the Julia process. On 2026-12-12 GDELT answered HTTP `429` to 8 of 28 requests sent 6.5 seconds apart, each tried three times, so the capture script uses `10.0` seconds.
- **Retries.** An HTTP `429`, an HTTP status of `500` or above, and a transport failure are retried after `15`, `30`, and `60` seconds, then raised. Any other status is raised at once.
- **The current recorder does not change in this plan.** The files `src/GdeltRecorder.jl`, `bin/`, and `config/` stay as they are, and the 162 recorder tests keep passing.
- **Fixtures.** A fixture is a real GDELT response, trimmed to at most 5 records or 20 lines, and at most 20 KB. A fixture holds no made-up record.
- **Code conventions.** Read `src/Recorder.jl`, `src/Utility.jl`, the first 120 lines of `src/Types.jl`, and lines 4005 to 4085 of `src/Factory.jl` in `kalshi-api-sdk` before writing code, and match them:
  - a banner at the top of each file, and rulers around the types, the private methods, and the public methods;
  - a docstring on every type and function, with the signature, the purpose, `### Fields` or `### Arguments`, `### Returns`, and `### Throws` where the function throws;
  - a private helper starts with an underscore, and every function declares its return type;
  - explicit `if` blocks with the condition compared to `true` or `false`; no `x || return`, no `cond && action`, no ternary, no closure or `do` block where a named function reads as well;
  - a comment that ends in ` -` above each step, and a semicolon at the end of each statement.
- **Writing rules for docstrings and comments.** Use the exact GDELT term. Name the thing at every mention; no "it", "this", "the above". Never start a sentence with a backticked name: write "The `build` method fills…", not "`build` fills…".
- **Commits.** One commit per task, on the branch `feature/gdelt-sdk`. Never push. End each commit message with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Review Focus

Each line is pinned by a test in the task named at its end.

1. **A query with no matches.** GDELT answers `{}` or an empty `timeline` list. The `api` method returns a `DataFrame` with zero rows and the documented columns. (Tasks 3, 4, 5)
2. **An error sent with HTTP `200`.** GDELT answers a short plain-text message, e.g. for a query that is too short, where JSON was expected. The `api` method throws a `GdeltError` whose message holds that text, not a JSON parse error. (Task 3)
3. **Query text that needs encoding.** A query with a quoted phrase, a colon operator, and a non-ASCII letter, e.g. `"federal reserve" sourcecountry:US café`, reaches the server unchanged after decoding. (Task 3)
4. **A time stamp with no file.** GDELT has no file for the stamp, and answers `404`. The `api` method throws a `GdeltError` with the status `404` and the address. The error is not retried. (Task 6)
5. **A damaged row in a file.** A row with the wrong number of columns is left out of the table, and the count of such rows is in the table's metadata under the key `"malformed_rows"`. Bytes that are not valid UTF-8 are replaced, and the row is kept. (Task 6)

## File Structure

| File | Responsibility |
|---|---|
| `Project.toml` | The name `GdeltSDK`, the UUID, the dependencies, `[compat]`, the `Test` target |
| `src/GdeltSDK.jl` | Imports, includes, exports; nothing else |
| `src/Types.jl` | The constants, `GdeltClient`, `GdeltError`, the abstract hierarchy |
| `src/types/Query.jl`, `src/types/Files.jl`, `src/types/Datasets.jl` | The endpoint models, included by `src/Types.jl` |
| `src/Utility.jl` | Time stamps, zip and gzip, tab-separated rows, JSON lines |
| `src/Factory.jl` | The shared `_assert_*` and `_*_value` helpers, and the `GdeltClient` keyword constructor |
| `src/factory/Query.jl`, `src/factory/Files.jl`, `src/factory/Datasets.jl` | The `build` and `url` methods, included by `src/Factory.jl` |
| `src/Handler.jl` | The `process_*_response_dataframe` functions and `_default_handler` |
| `src/Network.jl` | The pacing, the HTTP call with retries, `api`, `download` |
| `test/runtests.jl` | Includes the other test files |
| `test/server.jl` | The local HTTP server and the fixture helpers |
| `test/recorder.jl` | The 162 current recorder tests, moved from `test/runtests.jl` unchanged |
| `test/client.jl`, `test/query.jl`, `test/files.jl`, `test/datasets.jl`, `test/operations.jl` | The package tests |
| `test/fixtures/` | The saved GDELT responses |
| `scripts/capture_fixtures.jl`, `scripts/smoke.jl` | The two scripts that call GDELT |

---

### Task 1: The package, the client, and the error

**Files:**
- Modify: `Project.toml`, `.gitignore`
- Create: `src/GdeltSDK.jl`, `src/Types.jl`, `src/Factory.jl`, `test/client.jl`, `test/recorder.jl`
- Modify: `test/runtests.jl` (its current content moves to `test/recorder.jl`)

**Interfaces:**
- Produces:
  - `const GDELT_API_BASE_URL = "https://api.gdeltproject.org"` and `const GDELT_DATA_BASE_URL = "https://data.gdeltproject.org"`
  - `mutable struct GdeltClient` with the fields `api_base_url::String`, `data_base_url::String`, `user_agent::String`, `timeout_seconds::Float64`, `min_interval_seconds::Float64`, `retry_wait_seconds::Vector{Float64}`
  - `GdeltClient(; api_base_url = GDELT_API_BASE_URL, data_base_url = GDELT_DATA_BASE_URL, user_agent = "GdeltSDK.jl", timeout_seconds = 120.0, min_interval_seconds = 5.0, retry_wait_seconds = [15.0, 30.0, 60.0])`
  - `struct GdeltError <: Exception` with the fields `status::Union{Nothing,Int}`, `url::String`, `message::String`. The status is `nothing` for a transport failure.
  - `abstract type AbstractGdeltEndpointModel end` and the nine abstract types of the spec section "The type hierarchy", with those exact names.

- [ ] **Step 1: Move the recorder tests.** Run `git mv test/runtests.jl test/recorder.jl`. Create `test/runtests.jl` that holds `using Test`, one `@testset "GdeltSDK"` block, and inside the block `include("recorder.jl")` and `include("client.jl")`.

- [ ] **Step 2: Write the failing test** in `test/client.jl`:

```julia
using GdeltSDK

@testset "the client" begin
    client = GdeltClient();
    @test client.api_base_url == "https://api.gdeltproject.org"
    @test client.data_base_url == "https://data.gdeltproject.org"
    @test client.min_interval_seconds == 5.0
    @test client.retry_wait_seconds == [15.0, 30.0, 60.0]
    @test_throws ArgumentError GdeltClient(min_interval_seconds = 4.9)          # the real host has a floor
    @test_throws ArgumentError GdeltClient(api_base_url = "https://api.gdeltproject.org/", min_interval_seconds = 0.0)
    local_client = GdeltClient(api_base_url = "http://127.0.0.1:8080", min_interval_seconds = 0.0);
    @test local_client.min_interval_seconds == 0.0                            # any other host takes any interval
    @test_throws ArgumentError GdeltClient(timeout_seconds = 0.0)
    @test_throws ArgumentError GdeltClient(retry_wait_seconds = [-1.0])
    @test sprint(showerror, GdeltError(404, "https://x/y", "Not Found")) == "GdeltError: HTTP 404 from https://x/y: Not Found"
    @test sprint(showerror, GdeltError(nothing, "https://x/y", "connection refused")) == "GdeltError: no response from https://x/y: connection refused"
    @test AbstractGdeltDocEndpointModel <: AbstractGdeltQueryEndpointModel
    @test AbstractGdeltQueryEndpointModel <: AbstractGdeltEndpointModel
    @test AbstractGdeltEventsFileEndpointModel <: AbstractGdeltFileEndpointModel
    @test AbstractGdeltLookupEndpointModel <: AbstractGdeltEndpointModel
end
```

- [ ] **Step 3: Run the test to verify that it fails.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: an error that the package `GdeltSDK` is not found.

- [ ] **Step 4: Write `Project.toml`.** Set `name = "GdeltSDK"`, the UUID from `uuid4()`, `authors = ["Cornell MEng Prediction Markets Team"]`, and `version = "0.1.0"`. Add `HTTP`, `JSON`, `DataFrames`, `Dates`, `TOML`, `SHA`, and `Downloads` with `Pkg.add`; `CodecZlib`, `MD5`, and `ZipArchives` are already listed. Add `Test` under `[extras]` and `test = ["Test"]` under `[targets]`. Set each `[compat]` lower bound to the major version that `Pkg.status()` shows. Delete `Manifest.toml` from git and add `/Manifest.toml` to `.gitignore`, as `kalshi-api-sdk` does.

- [ ] **Step 5: Write `src/Types.jl`, `src/Factory.jl`, and `src/GdeltSDK.jl`.** The file `src/Types.jl` holds the two constants, `GdeltClient` with an inner constructor that takes the six fields in order, `GdeltError` with its `Base.showerror` method, and the abstract types. The file `src/Factory.jl` holds the keyword constructor, which throws `ArgumentError` for the cases in the test. The floor applies when `rstrip(api_base_url, '/')` equals `GDELT_API_BASE_URL`. The file `src/GdeltSDK.jl` imports, includes, and exports, in the layout of `src/KalshiSDK.jl`.

- [ ] **Step 6: Run the tests to verify that they pass.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: every test passes, with 162 passes from `test/recorder.jl`.

- [ ] **Step 7: Commit.** `git add -A Project.toml .gitignore src test && git commit -m "Make the repository a package, and add the client and the error"`

---

### Task 2: The network code

**Files:**
- Create: `src/Network.jl`, `test/server.jl`
- Modify: `src/GdeltSDK.jl`, `test/client.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: `GdeltClient`, `GdeltError` from Task 1.
- Produces:
  - `_pace!(client::GdeltClient, request_url::String)::Nothing`. The function waits only when the host of `request_url` is the host of `client.api_base_url`. The time of the last request is in `const _LAST_REQUEST_TIME = Dict{String,Float64}()`, keyed by host and guarded by `const _PACE_LOCK = ReentrantLock()`.
  - `_http_get(client::GdeltClient, request_url::String)::Vector{UInt8}`. The function paces, sends a GET with the `User-Agent` header and `readtimeout = client.timeout_seconds`, follows redirects, retries as the Global Constraints say, and throws `GdeltError`. The `message` field holds the first 300 characters of the response body, or of the rendered transport error.
  - In `test/server.jl`: `fixture(name::String)::Vector{UInt8}`, which reads `test/fixtures/<name>`; `start_server(respond::Function)::Tuple{HTTP.Server,String}`, where `respond(request::HTTP.Request)::HTTP.Response` and the second value is the base URL, e.g. `"http://127.0.0.1:18801"`; and `test_client(base_url::String)::GdeltClient`, which returns a client with both hosts set to `base_url`, `min_interval_seconds = 0.0`, and `retry_wait_seconds = [0.0, 0.0, 0.0]`. The file `test/runtests.jl` of `kalshi-api-sdk` has a `free_port()` helper to copy.

- [ ] **Step 1: Write the failing tests** in `test/client.jl`, each in its own `@testset`, using a `respond` function that counts its calls:
  - **"a 200 returns the body"**: the `_http_get` function returns `Vector{UInt8}("hello")`, and the request carried the header `User-Agent: GdeltSDK.jl`.
  - **"a 429 is retried"**: the server answers `429` twice and then `200`. The `_http_get` function returns the body, and the server saw 3 requests.
  - **"a 500 is retried, then raised"**: the server always answers `503`. The `_http_get` function throws `GdeltError` with `status == 503`, and the server saw 4 requests (one try and three retries).
  - **"a 404 is raised at once"**: the `_http_get` function throws `GdeltError` with `status == 404`, and the server saw 1 request.
  - **"a transport failure has no status"**: a client whose `api_base_url` is `"http://127.0.0.1:<a free port with no server>"` throws `GdeltError` with `status === nothing`, after 4 attempts.
  - **"a redirect is followed"**: the server answers `301` with a `Location` header for `/old` and `200` for `/new`.
  - **"requests to the API host are paced"**: with `min_interval_seconds = 0.3`, three calls take at least `0.6` seconds measured with `time()`. A second client with the same `api_base_url`, built after the first, shares the clock: one call on each client takes at least `0.3` seconds.
  - **"requests to the data host are not paced"**: with `min_interval_seconds = 5.0` on a client whose `data_base_url` is the local server and whose `api_base_url` is `"http://127.0.0.1:1"`, three calls to the data host take under `2.0` seconds.

- [ ] **Step 2: Run the tests to verify that they fail.** Expected: `UndefVarError: _http_get`. The tests call the private names as `GdeltSDK._http_get`.

- [ ] **Step 3: Write `src/Network.jl`** with `_pace!` and `_http_get`. Call `HTTP.get(request_url, headers; status_exception = false, redirect = true, readtimeout = ..., retry = false)`. An exception from `HTTP.get` is the transport failure; a returned response carries the status.

- [ ] **Step 4: Run the tests to verify that they pass.**

- [ ] **Step 5: Commit.** `git commit -m "Add the paced HTTP call, with retries"`

---

### Task 3: The DOC 2.0 article list, end to end

This task proves the pattern that every later model copies.

**Files:**
- Create: `src/types/Query.jl`, `src/factory/Query.jl`, `src/Handler.jl`, `scripts/capture_fixtures.jl`, `test/query.jl`, `test/fixtures/doc_artlist.json`, `test/fixtures/doc_empty.json`, `test/fixtures/doc_error.txt`
- Modify: `src/Types.jl`, `src/Factory.jl`, `src/Network.jl`, `src/GdeltSDK.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: `_http_get`, `start_server`, `fixture`, `test_client`.
- Produces:
  - `mutable struct MyGdeltDocArticleListEndpointModel <: AbstractGdeltDocEndpointModel` with the fields `query::String`, `timespan::Union{Nothing,String}`, `startdatetime::Union{Nothing,String}`, `enddatetime::Union{Nothing,String}`, `maxrecords::Union{Nothing,Int64}`, `sort::Union{Nothing,String}`, and the empty constructor.
  - In `src/Factory.jl`, with the meaning of the functions of the same name in `kalshi-api-sdk`: `_assert_keys(data::NamedTuple, model::Type, name::String)::NamedTuple`, `_required_value(data, key::Symbol, kind::Type, name::String)`, `_optional_value(data, key::Symbol, kind::Type, name::String)`, `_assert_built(model, name::String)`, `_assert_text(value::Union{Nothing,String}, field::String, name::String)`, `_assert_between(value::Union{Nothing,Int64}, low::Int64, high::Int64, field::String, name::String)`, `_assert_one_of(value::Union{Nothing,String}, allowed::Vector{String}, field::String, name::String)`.
  - New in `src/Factory.jl`: `_assert_timespan(value::Union{Nothing,String}, units::Vector{String}, field::String, name::String)`, which accepts digits followed by one of `units`; `_assert_stamp(value::Union{Nothing,String}, field::String, name::String)`, which accepts 14 digits that parse as a `DateTime` with the format `yyyymmddHHMMSS`; `_assert_window(timespan, startdatetime, enddatetime, name::String)`, which refuses a `timespan` together with a start or an end, and an end before a start; and `_query_string(options::Vector{Pair{String,String}})::String`, which returns `""` for no options and otherwise `"?"` followed by the pairs, each value encoded with `HTTP.escapeuri`.
  - `build(model::Type{MyGdeltDocArticleListEndpointModel}, data::NamedTuple)::MyGdeltDocArticleListEndpointModel`, `_assert_endpoint(model::MyGdeltDocArticleListEndpointModel)`, and `url(client::GdeltClient, model::MyGdeltDocArticleListEndpointModel)::String`.
  - `_json_body(model::Type, body::String)::Dict{String,Any}` in `src/Handler.jl`. The function returns an empty dictionary for a blank body, and throws `GdeltError(200, "", <the first 300 characters of the body>)` when the body is not a JSON object.
  - `process_articles_response_dataframe(model::Type, body::String)::DataFrame`, with the columns `url`, `url_mobile`, `title`, `seendate::DateTime`, `socialimage`, `domain`, `language`, `sourcecountry`, from the key `"articles"`.
  - `_default_handler(model::Type{T}, body::String) where T <: AbstractGdeltEndpointModel`, with one method per model type.
  - `api(client::GdeltClient, model::AbstractGdeltEndpointModel; handler::Function = _default_handler)::DataFrame`. The method calls `url`, then `_http_get`, then `handler(typeof(model), String(body))`.

- [ ] **Step 1: Write `scripts/capture_fixtures.jl`.** The script takes the names of the fixtures to capture as arguments, and captures every fixture when there are none. A table at the top of the script maps a fixture name to the address to request and the trimming to apply. The script waits `10.0` seconds between requests to the API host, retries a `429` after `60` seconds, trims the response, and writes `test/fixtures/<name>`. The script uses the `Downloads` standard library, so that the script runs before the package works. Add the rows `doc_artlist.json` (`query=inflation`, `mode=artlist`, `format=json`, `timespan=1d`, `maxrecords=5`), `doc_empty.json` (`query=zzzqqqxxxyyy`, the same mode), and `doc_error.txt` (`query=a`, which GDELT refuses as too short).

- [ ] **Step 2: Capture the three fixtures.** Run `julia --project=. --startup-file=no scripts/capture_fixtures.jl doc_artlist.json doc_empty.json doc_error.txt`. Expected: three files in `test/fixtures/`; `doc_artlist.json` holds the key `"articles"` with 5 entries. Open each file and confirm its content before writing the tests. If `doc_error.txt` is JSON, find a request that GDELT refuses in plain text (a query of one letter, or a `timespan` of `1min`) and use that request.

- [ ] **Step 3: Write the failing tests** in `test/query.jl`:

```julia
@testset "DOC 2.0 article list" begin
    name = MyGdeltDocArticleListEndpointModel;

    # build checks every value -
    model = build(name, (query = "inflation", timespan = "1d", maxrecords = 5, sort = "datedesc"));
    @test model.query == "inflation" && model.maxrecords == 5 && model.startdatetime === nothing
    @test_throws ArgumentError build(name, (timespan = "1d",))                             # query is required
    @test_throws ArgumentError build(name, (query = " ",))                                  # blank text
    @test_throws ArgumentError build(name, (query = "x", limit = 5))                        # unknown key
    @test_throws ArgumentError build(name, (query = "x", maxrecords = 251))                 # 1 to 250
    @test_throws ArgumentError build(name, (query = "x", maxrecords = "5"))                 # wrong type
    @test_throws ArgumentError build(name, (query = "x", sort = "newest"))                  # not in the list
    @test_throws ArgumentError build(name, (query = "x", timespan = "1year"))               # min, h, hours, d, days, w, weeks, m, months
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "2026121"))        # 14 digits
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "20261301000000")) # month 13
    @test_throws ArgumentError build(name, (query = "x", timespan = "1d", startdatetime = "20261201000000"))
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "20261202000000", enddatetime = "20261201000000"))

    # url encodes the query, sets the mode and the format, and leaves out what is not set -
    client = GdeltClient();
    @test url(client, model) == "https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=5&sort=datedesc"
    @test url(client, build(name, (query = "x",))) == "https://api.gdeltproject.org/api/v2/doc/doc?query=x&mode=artlist&format=json"
end
```

Add three more `@testset` blocks that use `start_server`:
  - **"api returns the articles"**: the server answers `fixture("doc_artlist.json")`. The table has 5 rows, `names(table) == ["url", "url_mobile", "title", "seendate", "socialimage", "domain", "language", "sourcecountry"]`, `eltype(table.seendate) == DateTime`, and `table.url[1]` equals the `url` of the first article in the fixture, read with `JSON.parse`.
  - **"the query reaches the server unchanged"** (Review Focus 3): the `respond` function saves `request.target`. After `api` with `query = "\"federal reserve\" sourcecountry:US café"`, `HTTP.queryparams(HTTP.URI(target))["query"]` equals that query.
  - **"no matches, and an error sent with HTTP 200"** (Review Focus 1 and 2): with `fixture("doc_empty.json")`, the table has 0 rows and the same 8 column names. With `fixture("doc_error.txt")` and the status `200`, `api` throws `GdeltError`, and `occursin(strip(String(fixture("doc_error.txt")))[1:20], error.message)` is `true`.

- [ ] **Step 4: Run the tests to verify that they fail.** Expected: `UndefVarError: MyGdeltDocArticleListEndpointModel`.

- [ ] **Step 5: Write the model, the helpers, `build`, `url`, the handler, and `api`.** The `seendate` values look like `20261212T013000Z`; parse them with the format `yyyymmddTHHMMSSZ`. The order of the query pairs in the address is `query`, `mode`, `format`, then the optional fields in the order of the struct. The accepted `sort` values are `datedesc`, `dateasc`, `tonedesc`, `toneasc`, and `hybridrel`.

- [ ] **Step 6: Run the tests to verify that they pass.**

- [ ] **Step 7: Commit.** `git commit -m "Add the DOC 2.0 article list model, with build, url, and api"`

---

### Task 4: The other 14 DOC 2.0 modes

**Files:**
- Modify: `src/types/Query.jl`, `src/factory/Query.jl`, `src/Handler.jl`, `src/GdeltSDK.jl`, `scripts/capture_fixtures.jl`, `test/query.jl`
- Create: one fixture per mode, `test/fixtures/doc_<mode>.json`

**Interfaces:**
- Consumes: everything Task 3 produces.
- Produces: the 14 models in the table, each with `build`, `_assert_endpoint`, `url`, and a `_default_handler` method; and the handlers `process_images_response_dataframe`, `process_timeline_response_dataframe`, `process_tonechart_response_dataframe`, and `process_wordcloud_response_dataframe`.

| Model | `mode` | Fields beyond `query`, `timespan`, `startdatetime`, `enddatetime` |
|---|---|---|
| `MyGdeltDocArticleGalleryEndpointModel` | `artgallery` | `maxrecords`, `sort` |
| `MyGdeltDocImageCollageEndpointModel` | `imagecollage` | `maxrecords`, `sort` |
| `MyGdeltDocImageCollageInfoEndpointModel` | `imagecollageinfo` | `maxrecords`, `sort` |
| `MyGdeltDocImageGalleryEndpointModel` | `imagegallery` | `maxrecords`, `sort` |
| `MyGdeltDocImageCollageShareEndpointModel` | `imagecollageshare` | `maxrecords`, `sort` |
| `MyGdeltDocTimelineVolumeEndpointModel` | `timelinevol` | `timelinesmooth` |
| `MyGdeltDocTimelineVolumeRawEndpointModel` | `timelinevolraw` | `timelinesmooth` |
| `MyGdeltDocTimelineVolumeInfoEndpointModel` | `timelinevolinfo` | `timelinesmooth` |
| `MyGdeltDocTimelineToneEndpointModel` | `timelinetone` | `timelinesmooth` |
| `MyGdeltDocTimelineLanguageEndpointModel` | `timelinelang` | `timelinesmooth` |
| `MyGdeltDocTimelineSourceCountryEndpointModel` | `timelinesourcecountry` | `timelinesmooth` |
| `MyGdeltDocToneChartEndpointModel` | `tonechart` | none |
| `MyGdeltDocWordCloudImageTagsEndpointModel` | `wordcloudimagetags` | none |
| `MyGdeltDocWordCloudImageWebTagsEndpointModel` | `wordcloudimagewebtags` | none |

The field `timelinesmooth::Union{Nothing,Int64}` takes `1` to `30`. The field `maxrecords` takes `1` to `250`.

Shapes seen on 2026-12-12:
- A timeline mode answers `{"query_details": {"title", "date_resolution"}, "timeline": [{"series", "data": [{"date", "value", ...}]}]}`. The timeline table has one row per series and time step, with the columns `series`, `date::DateTime`, `value::Float64`, and any other key of a `data` entry as a further column. The values of `query_details` go into the table's metadata under the keys `"title"` and `"date_resolution"`.
- The `tonechart` mode answers `{"tonechart": [{"bin", "count", "toparts": [{"url", "title"}]}]}`. The table has the columns `bin::Int64`, `count::Int64`, `toparts`, where `toparts` keeps the list.
- The `imagecollageshare` mode answers `{"imagecollage": [{"imageurl", "sourcearticleurl"}]}`. The image tables have one row per image, with the keys of an entry as columns.

- [ ] **Step 1: Add the 14 rows to `scripts/capture_fixtures.jl` and capture them.** Use `query=inflation` and `timespan=7d` for the timeline modes, so that the `data` lists are not empty, and `maxrecords=5` where the mode takes `maxrecords`. Open each fixture. For a mode whose fixture is `{}`, try `query=(sourcecountry:US)` and then `timespan=1m`; if GDELT still answers `{}` to a JSON request, keep the `{}` fixture, give the mode the columns that the DOC 2.0 documentation post names, and record the mode in a list at the top of `test/query.jl` named `MODES_WITHOUT_LIVE_ROWS`.

- [ ] **Step 2: Write the failing tests.** One table-driven `@testset` loops over the 14 rows of `(model, mode, fixture, extra field, expected columns)` and checks, for each row: `build` with only `query` succeeds; `build` refuses an unknown key and a field of another group (`maxrecords` on a timeline model, `timelinesmooth` on an image model); `url` holds `mode=<mode>&format=json`; `api` against the fixture returns a table with the expected columns and the number of rows counted from the fixture with `JSON.parse`; and `api` against `doc_empty.json` returns 0 rows with the same columns (Review Focus 1). The expected columns of each row are written out as a vector of strings, read from the captured fixture.

- [ ] **Step 3: Run the tests to verify that they fail.**

- [ ] **Step 4: Write the 14 models, their `build` and `url` methods, and the four handlers.** Each model has its own struct, docstring, `build`, and `url`, written out as in Task 3; the docstring of each model says in one sentence what the mode returns, in the words of the DOC 2.0 documentation post.

- [ ] **Step 5: Run the tests to verify that they pass.**

- [ ] **Step 6: Commit.** `git commit -m "Add the other DOC 2.0 modes"`

---

### Task 5: Context 2.0, TV 2.0, TV AI, and GKG GeoJSON 1.0

**Files:**
- Modify: `src/types/Query.jl`, `src/factory/Query.jl`, `src/Handler.jl`, `src/GdeltSDK.jl`, `scripts/capture_fixtures.jl`, `test/query.jl`
- Create: `test/fixtures/context_artlist.json`, `test/fixtures/tv_<mode>.json`, `test/fixtures/tvai_<mode>.json`, `test/fixtures/gkg_geojson.json`

**Interfaces:**
- Consumes: Tasks 3 and 4.
- Produces:
  - `MyGdeltContextArticleListEndpointModel <: AbstractGdeltContextEndpointModel`, path `/api/v2/context/context`, `mode=artlist`. Fields: `query`, `timespan`, `startdatetime`, `enddatetime`, `maxrecords` (`1` to `200`), `isquote::Union{Nothing,Bool}` (sent as `isquote=1`), `searchlang::Union{Nothing,String}`, `sort` (`datedesc`, `dateasc`).
  - Ten models `<: AbstractGdeltTelevisionEndpointModel`, path `/api/v2/tv/tv`: `MyGdeltTelevisionClipGalleryEndpointModel` (`clipgallery`), `...ShowChartEndpointModel` (`showchart`), `...StationChartEndpointModel` (`stationchart`), `...StationDetailsEndpointModel` (`stationdetails`), `...TimelineVolumeEndpointModel` (`timelinevol`), `...TimelineVolumeHeatmapEndpointModel` (`timelinevolheatmap`), `...TimelineVolumeStreamEndpointModel` (`timelinevolstream`), `...TimelineVolumeNormalizedEndpointModel` (`timelinevolnorm`), `...TrendingTopicsEndpointModel` (`trendingtopics`), `...WordCloudEndpointModel` (`wordcloud`).
  - The TV AI models, `MyGdeltTelevisionAI<Mode>EndpointModel <: AbstractGdeltTelevisionEndpointModel`, path `/api/v2/tvai/tvai`, one for each mode that the TV AI documentation lists.
  - `MyGdeltGkgGeoJsonEndpointModel <: AbstractGdeltGeoEndpointModel`, path `/api/v1/gkg_geojson`. The parameter names of this API are upper case: `QUERY`, `TIMESPAN` (minutes, `15` to `1440`), `OUTPUTTYPE`, `OUTPUTFIELDS`, `MAXROWS`. The table has one row per feature, with `longitude`, `latitude`, and each key of `properties` as a column.

TV 2.0 fields, from the documentation post `gdelt-2-0-television-api-debuts`: every mode but `stationdetails` and `trendingtopics` takes `query` (required), `timespan` (units `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, `years`), `startdatetime`, `enddatetime`, and `last24::Union{Nothing,Bool}`. The timeline and chart modes also take `datacomb`, `datanorm` (`perc`, `raw`), `dateres` (`hour`, `day`, `week`, `month`, `year`), `timelinesmooth`, and `timezoneadj`. The `clipgallery` mode takes `maxrecords` (`1` to `3000`) and `sort` (`datedesc`, `dateasc`). The `stationdetails` and `trendingtopics` modes take no field, so `build(model, NamedTuple())` and `build(model)` both work.

Shapes seen on 2026-12-12, for the window 2024-09-01 to 2024-09-08:
- The four timeline modes of TV 2.0, and `timelinevol` of TV AI, answer the timeline shape of Task 4, with `query_details` holding `title`, `time`, and `date_resolution`. The dates look like `20240901T000000Z`.
- The `clipgallery` mode of TV 2.0 answers `{"query_details", "clips": [{"preview_url", "ia_show_id", "date", "station", "show", "show_date", "preview_thumb", "snippet"}]}`. The `date` and `show_date` values look like `2024-09-05T16:28:06Z`.
- The `clipgallery` mode of TV AI answers `clips` entries with other keys: `iaClipUrl`, `iaShowId`, `date`, `station`, `show`, `dateShow`, `iaThumbnailUrl`, `ocr`, `asr`, `caption`, `captionNlp`, `visualEntities`.
- The `showchart` and `stationchart` modes answer `{"showchart": [{"show", "count"}]}` and `{"stationchart": [{"station", "count"}]}`. The `wordcloud` mode answers `{"wordcloud": [{"label", "count"}]}`.
- The `trendingtopics` mode answers `{"DateGenerated:", "OverallTrendingTopics", "StationTrendingTopics": [{"Station", "Topics"}], "StationTopTopics": [{"Station", "Topics"}], "OverallTrendingPhrases"}`, and every list of topics was empty. The table has the columns `list`, `station`, and `topic`, one row per topic, where `list` is the name of the key the topic came from and `station` is `missing` for the two overall lists. This mode goes in `MODES_WITHOUT_LIVE_ROWS`.
- The GKG GeoJSON API answered `{"type": "FeatureCollection", "features": []}` for `QUERY=ECON_INFLATION` and `TIMESPAN=60`. Try `TIMESPAN=1440` and other themes from `LOOKUP-GKGTHEMES.TXT` for a fixture with features; if no request returns a feature, the model goes in `MODES_WITHOUT_LIVE_ROWS` with the columns `longitude`, `latitude`, `name`, and `url`.

- [ ] **Step 1: Read the TV AI documentation.** Find the post with `https://blog.gdeltproject.org/?s=tv+ai+api` and list its modes and query operators in a comment at the top of the TV AI part of `src/types/Query.jl`. If the documentation cannot be found, send each TV 2.0 mode name to `/api/v2/tvai/tvai` and keep the modes that answer JSON.

- [ ] **Step 2: Add the rows to `scripts/capture_fixtures.jl` and capture them.** The television archive ends on 2024-10-10, so every television row uses `startdatetime=20240901000000` and `enddatetime=20240908000000`, with `query=inflation station:CNN`. A `stationdetails` response of 159 stations was seen on 2026-12-12 with the keys `StationID`, `Description`, `Market`, `Network`, `StartDate`, `EndDate`; trim the fixture to 5 stations.

- [ ] **Step 3: Write the failing tests**, table-driven as in Task 4: `build` accepts its fields and refuses the others, `url` holds the path and the mode, `api` returns the expected columns and row count from the fixture, and an empty answer (`{}`, which TV 2.0 returned on 2026-12-12 for a window after the archive ends) gives 0 rows with the same columns (Review Focus 1). For `MyGdeltGkgGeoJsonEndpointModel`, also test that `url` writes the parameter names in upper case.

- [ ] **Step 4: Run the tests to verify that they fail.**

- [ ] **Step 5: Write the models, the `build` and `url` methods, and the handlers** `process_clips_response_dataframe`, `process_stations_response_dataframe`, and `process_geojson_response_dataframe`. Reuse `process_timeline_response_dataframe` and `process_wordcloud_response_dataframe` where the fixture has the same shape.

- [ ] **Step 6: Run the tests to verify that they pass.**

- [ ] **Step 7: Commit.** `git commit -m "Add the Context 2.0, TV 2.0, TV AI, and GKG GeoJSON 1.0 models"`

---

### Task 6: The GDELT 2.0 file feeds, and the download verb

**Files:**
- Create: `src/Utility.jl`, `src/types/Files.jl`, `src/factory/Files.jl`, `test/files.jl`, fixtures `lastupdate.txt`, `lastupdate-translation.txt`, `masterfilelist.txt`, `v2_events.zip`, `v2_mentions.zip`, `v2_gkg.zip`
- Modify: `src/Types.jl`, `src/Factory.jl`, `src/Handler.jl`, `src/Network.jl`, `src/GdeltSDK.jl`, `scripts/capture_fixtures.jl`, `test/runtests.jl`

**Interfaces:**
- Produces, in `src/Utility.jl`:
  - `_unzip_single(bytes::Vector{UInt8})::Vector{UInt8}`, which returns the one entry of a zip and throws `ArgumentError` when the zip holds another number of entries.
  - `_gunzip(bytes::Vector{UInt8})::Vector{UInt8}`.
  - `_valid_text(bytes::Vector{UInt8})::String`, which replaces each byte sequence that is not valid UTF-8 with `'�'`.
  - `_tabbed_table(text::String, columns::Vector{String})::DataFrame`, which splits on `'\n'`, strips a trailing `'\r'`, skips blank lines, splits on `'\t'`, leaves out a row whose field count is not `length(columns)`, and stores the number of such rows in `metadata(table, "malformed_rows")`. Every column is `String`.
  - `_parse_columns!(table::DataFrame, kinds::Dict{String,Type})::DataFrame`, which converts the named columns to `Int64` or `Float64`, with `missing` for an empty field.
  - `_file_list_table(text::String)::DataFrame`, with the columns `time::DateTime`, `url::String`, `name::String`, `size::Union{Missing,Int64}`, `md5::Union{Missing,String}`. A line is `<size> <md5> <url>` or `<url>`. The `time` is parsed from the leading 14 or 8 digits of the name. A line that fits neither form is skipped.
- Produces, the models:
  - `MyGdeltLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel`, field `translated::Bool` (default `false`), address `gdeltv2/lastupdate.txt` or `gdeltv2/lastupdate-translation.txt`.
  - `MyGdeltMasterFileListEndpointModel <: AbstractGdeltFileListEndpointModel`, fields `translated::Bool`, `start::Union{Nothing,DateTime}`, `stop::Union{Nothing,DateTime}`. The `api` method has its own method for this model, which reads the list with `_http_get_lines` and keeps the lines whose time is in the window. Task 8 reuses that method for its two streamed file lists through the trait `_is_streamed_list(model::Type)::Bool`.
  - `MyGdeltEventsFileEndpointModel`, `MyGdeltMentionsFileEndpointModel`, and `MyGdeltGkgFileEndpointModel`, each `<: AbstractGdeltEventsFileEndpointModel`, with the fields `stamp::String` (14 digits, required) and `translated::Bool`. The addresses are in the spec table "GDELT 2.0 and 1.0 file feeds".
  - `const GDELT_EVENT_COLUMNS` (61 names), `const GDELT_MENTION_COLUMNS` (16 names), `const GDELT_GKG_COLUMNS` (27 names), exported, with the names of the GDELT 2.0 Event codebook and the GKG 2.1 codebook.
  - `_http_get_lines(client::GdeltClient, request_url::String, keep::Function)::Vector{String}` in `src/Network.jl`, which reads the response as a stream and returns the lines for which `keep(line)` is `true`.
  - `download(client::GdeltClient, model::Union{AbstractGdeltFileEndpointModel,AbstractGdeltFileListEndpointModel}, directory::AbstractString)::String`, which saves the body under the last part of the address, written first to a `.part` name and then renamed, and returns the path.
  - `_is_binary(model::Type)::Bool`, `false` by default and `true` for a file model. The `api` method passes the body to the handler as `Vector{UInt8}` when `_is_binary` is `true`, and as `String` otherwise.

- [ ] **Step 1: Get the column names.** GDELT publishes header files at `http://data.gdeltproject.org/api/v2/guides/` and `https://www.gdeltproject.org/data/lookups/` (`CSV.header.dailyupdates.txt` for the 1.0 events). Take the 2.0 names from the two codebook PDFs named in the spec section "Tables", and write the three constants. Record in a comment above each constant the document and the page that the names come from.

- [ ] **Step 2: Capture the fixtures.** The two `lastupdate` files are saved whole. For `masterfilelist.txt`, save the first 10 lines and the last 10 lines, read with an HTTP `Range` request. For each of the three zip fixtures, download the newest file that `lastupdate.txt` names, keep the first 5 rows, and write a new zip with one entry. The script then adds two rows to `v2_gkg.zip`: a copy of the first row with its last column removed, and a copy of the first row with the bytes `0xff 0xfe` put into its `DocumentIdentifier` field. The fixture `v2_gkg.zip` therefore has 7 lines. A comment in the script says that those two rows are damaged on purpose. They are the only rows in any fixture that GDELT did not write.

- [ ] **Step 3: Write the failing tests** in `test/files.jl`:
  - **"latest files"**: 3 rows; `names(table) == ["time", "url", "name", "size", "md5"]`; `table.name[3]` ends with `.gkg.csv.zip`; `table.size[3]` equals the first number of the third line of the fixture; `url(client, build(MyGdeltLatestFilesEndpointModel, (translated = true,)))` ends with `gdeltv2/lastupdate-translation.txt`.
  - **"master file list, with a window"**: the server streams the 20-line fixture. With `start` and `stop` set around the last 10 lines, the table has those rows only. With neither set, the table has every row. The `build` method refuses a `stop` before a `start`.
  - **"events, mentions, and GKG files"**: for each model, `names(table)` equals the constant, the events and mentions tables have 5 rows and the GKG table has 6 rows, and one numeric column (`GoldsteinScale` for events) has the element type `Union{Missing,Float64}`. The `build` method refuses a stamp that is not 14 digits and a stamp with month `13`.
  - **"a damaged row"** (Review Focus 5): the GKG fixture has 7 lines, and the table has 6 rows, because the row with a missing column is left out; `metadata(table, "malformed_rows") == 1`; and the last row holds `'\ufffd'` in its `DocumentIdentifier` column.
  - **"a stamp with no file"** (Review Focus 4): the server answers `404`. The `api` method throws `GdeltError` with `status == 404`, the `url` field ends with `20200101000000.gkg.csv.zip`, and the server saw 1 request.
  - **"download saves the file"**: the returned path is `joinpath(directory, "20261212124500.gkg.csv.zip")`, the bytes equal the fixture, and no `.part` file is left.


- [ ] **Step 4: Run the tests to verify that they fail.**

- [ ] **Step 5: Write `src/Utility.jl`, the models, `build`, `url`, the handlers** `process_file_list_response_dataframe`, `process_events_file_response_dataframe`, `process_mentions_file_response_dataframe`, `process_gkg_file_response_dataframe`, **and `download`.** A GKG column that holds a delimited list stays a `String`.

- [ ] **Step 6: Run the tests to verify that they pass.**

- [ ] **Step 7: Commit.** `git commit -m "Add the GDELT 2.0 file feeds and the download verb"`

---

### Task 7: The GDELT 1.0 file feeds

**Files:**
- Modify: `src/types/Files.jl`, `src/factory/Files.jl`, `src/Handler.jl`, `src/GdeltSDK.jl`, `scripts/capture_fixtures.jl`, `test/files.jl`
- Create: fixtures `v1_events_md5sums.txt`, `v1_events_filesizes.txt`, `v1_gkg_md5sums.txt`, `v1_gkg_filesizes.txt`, `v1_events.zip`, `v1_gkg.zip`, `v1_gkgcounts.zip`

**Interfaces:**
- Consumes: Task 6.
- Produces:
  - `MyGdeltV1EventsFileListEndpointModel` and `MyGdeltV1GkgFileListEndpointModel`, each `<: AbstractGdeltFileListEndpointModel`, no fields. The `url` method returns the address of `md5sums`. The `api` method has its own method for these two models, which requests `md5sums` and `filesizes` and joins the two lists on the file name into the file-list columns of Task 6.
  - `MyGdeltV1EventsFileEndpointModel`, field `name::String`: a date `yyyymmdd`, a month `yyyymm`, or a year `yyyy`, as the file list gives them. Address `events/<name>.export.CSV.zip` for a date, and `events/<name>.zip` for a month or a year.
  - `MyGdeltV1GkgFileEndpointModel` and `MyGdeltV1GkgCountsFileEndpointModel`, field `date::String` (`yyyymmdd`).
  - `const GDELT_V1_EVENT_COLUMNS` (58 names for the daily files, which end with `SOURCEURL`; the yearly and monthly files have the first 57), `const GDELT_V1_GKG_COLUMNS`, `const GDELT_V1_GKG_COUNT_COLUMNS`.

- [ ] **Step 1: Capture the fixtures**, trimmed as in Task 6. The 1.0 GKG files have a header row; the handler checks that the header row equals the constant and leaves the header row out of the table.
- [ ] **Step 2: Write the failing tests**: the joined file list has `size` and `md5` for a file that both lists name, and `missing` for a file that one list leaves out; each file model returns its constant's columns and 5 rows; `build(MyGdeltV1EventsFileEndpointModel, (name = "GDELT.MASTERREDUCEDV2.1979-2013",))` succeeds, `api` on that model throws `ArgumentError` whose message holds `download`, and `url` on that model ends with `events/GDELT.MASTERREDUCEDV2.1979-2013.zip`; a yearly events fixture row with 57 fields gives a table with 57 columns.
- [ ] **Step 3: Run the tests to verify that they fail.**
- [ ] **Step 4: Write the models, `build`, `url`, and the handlers.**
- [ ] **Step 5: Run the tests to verify that they pass.**
- [ ] **Step 6: Commit.** `git commit -m "Add the GDELT 1.0 file feeds"`

---

### Task 8: The other datasets and the lookup tables

**Files:**
- Create: `src/types/Datasets.jl`, `src/factory/Datasets.jl`, `test/datasets.jl`, one fixture per model
- Modify: `src/Types.jl`, `src/Factory.jl`, `src/Handler.jl`, `src/Utility.jl`, `src/GdeltSDK.jl`, `scripts/capture_fixtures.jl`, `test/runtests.jl`

**Interfaces:**
- Consumes: Tasks 2 and 6.
- Produces `_json_lines_table(text::String)::DataFrame` in `src/Utility.jl`: one row per line that parses as a JSON object, the union of the top-level keys as columns in the order first seen, `missing` where a line lacks a key, a nested value kept as parsed, and the number of lines that do not parse in `metadata(table, "malformed_rows")`.
- Produces the models. The file models are `<: AbstractGdeltGraphFileEndpointModel`; the lookup models are `<: AbstractGdeltLookupEndpointModel`.

| Model | Fields | Address under `data_base_url` | Format |
|---|---|---|---|
| `MyGdeltQuotationGraphFileEndpointModel` | `stamp` | `gdeltv3/gqg/<stamp>.gqg.json.gz` | JSON lines |
| `MyGdeltEmbeddedMetadataGraphFileEndpointModel` | `stamp` | `gdeltv3/gemg/<stamp>.gemg.json.gz` | JSON lines |
| `MyGdeltRelationshipGraphFileEndpointModel` | `stamp` | `gdeltv3/grg/<stamp>.grg.vcn.json.gz` | JSON lines |
| `MyGdeltDifferenceGraphFileEndpointModel` | `stamp` | `gdeltv3/gdg/<stamp>.gdg.v3.json.gz` | JSON lines |
| `MyGdeltFrontpageGraphLatestFilesEndpointModel` | none | `gdeltv3/gfg/alpha/lastupdate.txt` | file list |
| `MyGdeltFrontpageGraphFileEndpointModel` | `stamp` | `gdeltv3/gfg/alpha/<stamp>.LINKS.TXT.gz` | tab-separated |
| `MyGdeltGeographicGraphFileListEndpointModel` | none | `gdeltv3/ggg/MASTERFILELIST.TXT` | file list |
| `MyGdeltGeographicGraphFileEndpointModel` | `date` | `gdeltv3/ggg/<date>.ggg.v1.english.json.gz` | JSON lines |
| `MyGdeltWebNGramsLatestFilesEndpointModel` | none | `gdeltv3/web/ngrams/LASTUPDATE.TXT` | file list |
| `MyGdeltWebNGramsFileListEndpointModel` | `start`, `stop` | `gdeltv3/web/ngrams/MASTERFILELIST.TXT` | file list, streamed |
| `MyGdeltWebNGramsFileEndpointModel` | `stamp`, `kind` (`1gram`, `2gram`, `chargram`) | `gdeltv3/web/ngrams/<stamp>.<kind>.txt.gz` | tab-separated |
| `MyGdeltEntityGraphFileListEndpointModel` | `start`, `stop` | `gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT` | file list, streamed |
| `MyGdeltEntityGraphFileEndpointModel` | `stamp` | `gdeltv3/geg_gcnlapi/<stamp>.geg-gcnlapi.json.gz` | JSON lines |
| `MyGdeltTelevisionNGramsFileListEndpointModel` | `station` | `gdeltv3/iatv/ngrams/FILELIST-<station>.TXT` | file list |
| `MyGdeltTelevisionNGramsFileEndpointModel` | `date`, `station`, `kind` (`1gram`, `2gram`) | `gdeltv3/iatv/ngrams/<date>.<station>.<kind>.txt.gz` | tab-separated |
| `MyGdeltVisualGkgLatestFilesEndpointModel` | none | `gdeltv2_cloudvision/lastupdate.txt` | file list |
| `MyGdeltVisualGkgFileEndpointModel` | `stamp` | `gdeltv2_cloudvision/<stamp>.imagetags.csv.gz` | tab-separated |
| `MyGdeltThemesLookupEndpointModel` | none | `api/v2/guides/LOOKUP-GKGTHEMES.TXT` | columns `theme`, `count::Int64` |
| `MyGdeltCountriesLookupEndpointModel` | none | `api/v2/guides/LOOKUP-COUNTRIES.TXT` | tab-separated |
| `MyGdeltLanguagesLookupEndpointModel` | none | `api/v2/guides/LOOKUP-LANGUAGES.TXT` | tab-separated |
| `MyGdeltImageTagsLookupEndpointModel` | none | `api/v2/guides/LOOKUP-IMAGETAGS.TXT` | tab-separated |
| `MyGdeltImageWebTagsLookupEndpointModel` | none | `api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT` | tab-separated |
| `MyGdeltGcamCodebookLookupEndpointModel` | none | `documentation/GCAM-MASTER-CODEBOOK.TXT` | tab-separated, with a header row |

On 2026-12-12 the per-minute graph files answered for the stamp `20261212120100` and not for `20261212120000`. Capture with a stamp that ends in `0100`.

- [ ] **Step 1: Capture one fixture per model**, trimmed to 5 lines and gzipped again where the source is gzipped. For each tab-separated file, take the column names from the announcement post of its dataset (the addresses are in the list of links on `https://www.gdeltproject.org/data.html`), write the names as an exported constant, and record the post in a comment above the constant. If a post gives no names for a file, name the columns `column1` to `columnN` and say so in the docstring of the model.

- [ ] **Step 2: Apply the inclusion rule of the spec** to the datasets under "Not resolved": Web NGrams 3.0, the GDELT Article List, the Visual Global Entity Graph 2.0, the television advertising inventory files, and the radio news ngrams. Read the announcement post of each, and request one file. A dataset whose file answers `200` gets a model and a row in the table of this task. Write the result for each of the five, with the address tried and the status, in `docs/superpowers/plans/2026-12-12-not-covered.md`; plan 4 copies that list into the README.

- [ ] **Step 3: Write the failing tests** in `test/datasets.jl`, table-driven over the rows: `build` accepts the fields and refuses a bad stamp, date, station (not letters and digits), or kind; `url` equals `data_base_url` joined with the address; `api` returns 5 rows. For a JSON-lines model, `names(table)` equals the keys of the first line of the fixture followed by any key that only a later line has. For a tab-separated model, `names(table)` equals the model's constant. For a file-list model, `names(table) == ["time", "url", "name", "size", "md5"]`. A separate `@testset` for `_json_lines_table` covers a line that lacks a key, a nested value, and a line that is not JSON.

- [ ] **Step 4: Run the tests to verify that they fail.**

- [ ] **Step 5: Write the models, `build`, `url`, and the handlers** `process_json_lines_file_response_dataframe`, `process_tabbed_file_response_dataframe`, and `process_lookup_response_dataframe`.

- [ ] **Step 6: Run the tests to verify that they pass.**

- [ ] **Step 7: Commit.** `git commit -m "Add the other GDELT datasets and the lookup tables"`

---

### Task 9: Every model, checked by reflection, and the smoke script

**Files:**
- Create: `test/operations.jl`, `scripts/smoke.jl`
- Modify: `test/runtests.jl`, `src/GdeltSDK.jl`

**Interfaces:**
- Consumes: every model of Tasks 3 to 8, and `const FIXTURE_OF = Dict{Type,String}`, which `test/operations.jl` defines with one entry per model.

- [ ] **Step 1: Write the test** in `test/operations.jl`. Find every exported concrete type `<: AbstractGdeltEndpointModel` with `names(GdeltSDK)`, as `ENDPOINT_TYPES` in `test/runtests.jl` of `kalshi-api-sdk` does. For each type, check:
  - the type has a docstring of at least 3 lines, found with `Docs.doc`, and the docstring holds `### Fields` and `### Constructors`;
  - a `build` method, a `url` method, and a `_default_handler` method exist for the type, found with `hasmethod`;
  - `FIXTURE_OF` has the type, and the fixture file exists and is at most 20 KB;
  - the type's name starts with `MyGdelt` and ends with `EndpointModel`.

  Also check that the number of types is at least 60, and that every export of `GdeltSDK` has a docstring.

- [ ] **Step 2: Run the test.** A model that fails a check is a gap in an earlier task: fix the model, not the check.

- [ ] **Step 3: Write `scripts/smoke.jl`.** The script builds one model of every endpoint type with the arguments of that type's fixture capture, calls `api` against GDELT with a default `GdeltClient` whose `min_interval_seconds` is `10.0`, and prints one line per endpoint: the model name, the number of rows, and the number of columns, or the error. The script exits with the status `1` when an endpoint that is not in `MODES_WITHOUT_LIVE_ROWS` returns an error.

- [ ] **Step 4: Run the smoke script once**, with `julia --project=. --startup-file=no scripts/smoke.jl`. Expected: no error line. The run takes about 10 minutes because of the pacing. Fix what the run finds, and add a test for each fix.

- [ ] **Step 5: Run the whole test suite.** Run `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`. Expected: every test passes, with the 162 recorder tests among them.

- [ ] **Step 6: Commit.** `git commit -m "Check every endpoint model by reflection, and add the smoke script"`
