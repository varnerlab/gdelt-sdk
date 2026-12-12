# GDELT MCP Server Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An MCP server in `gdelt-mcp/` that lets a language model search GDELT's news and television APIs, read GDELT's files, and call any endpoint of `GdeltSDK.jl`.

**Architecture:** The server is a module `GdeltMCP` that is loaded by `gdelt-mcp/Include.jl` and is not a package. Its protocol code (the server loop, the tool and server models, the argument readers, the paging of long results) is copied from `kalshi-mcp/src/` in `/Users/jdv27/Desktop/julia_work/kalshi-api-sdk` and renamed. The tools call `GdeltSDK.api(...)` with one `GdeltClient`, which the server builds once, so the 5-second pacing holds across tool calls.

**Tech Stack:** Julia 1.10+, `GdeltSDK`, `JSON`, `DataFrames`, `Dates`. No new dependency.

**Spec:** `docs/superpowers/specs/2026-12-12-gdelt-sdk-design.md`, section "The MCP server".

## Global Constraints

- The server has no write tool and no credentials.
- Every tool call runs in the one server process and uses the one `GdeltClient` of the server.
- A long table comes back in blocks of at most `300` rows and at most `50000` characters of JSON text, as in the Kalshi server.
- The server reads the list of endpoints from the package when it starts. A model that is added to the package is offered by `list_endpoints`, `describe_endpoint`, `read_endpoint`, and `download_data` with no change to the server.
- The start command is `julia --startup-file=no --project=. gdelt-mcp/server.jl`.
- The code conventions of the spec, section "Code conventions", hold for `gdelt-mcp/src/`. The Kalshi server's own style is kept where code is copied.
- No test sends a request to GDELT. The tests point the server's client at the local fixture server of `test/server.jl`.
- Nothing is pushed without the user's go-ahead.

## Review Focus

1. **GDELT limits requests (HTTP 429).** A tool call that GDELT refuses returns an MCP tool error whose text says that GDELT is limiting requests and to call again in a few minutes. The server keeps running. (Task 2)
2. **A second block of a long table.** A second call for the same endpoint and arguments with a later `first_row` returns rows from the table that the server already holds, with no second request to GDELT. (Task 2)
3. **An argument of the wrong kind or an unknown argument.** `maxrecords = "ten"`, `first_row = 0`, and an argument name that the tool does not have each return a tool error that names the argument. (Tasks 1, 2)
4. **A file name from the model.** `download_data` with the file name `../../x` writes inside `gdelt-mcp/downloads/` and nowhere else. (Task 2)
5. **A message that is not JSON, or a method that the server does not have.** The server answers with a JSON-RPC error and reads the next line. (Task 1)

---

## File Structure

| File | Holds |
|---|---|
| `gdelt-mcp/server.jl` | The entry point: includes `Include.jl`, builds the server, calls `serve` |
| `gdelt-mcp/Include.jl` | Activates the repository's environment and loads the module |
| `gdelt-mcp/src/GdeltMCP.jl` | The module: imports, includes, exports |
| `gdelt-mcp/src/Types.jl`, `Factory.jl` | `MyMCPToolModel`, `MyMCPServerModel`, and their `build` methods (copied) |
| `gdelt-mcp/src/Server.jl` | `process_message`, `serve` (copied) |
| `gdelt-mcp/src/Tools.jl` | The argument readers, the input schema, `_rows`, `_block` (copied, without the cursor) |
| `gdelt-mcp/src/Utility.jl` | `_safe_file_name`, `_new_file_path`, `_write_csv` (copied), `server_configuration`, the table cache |
| `gdelt-mcp/src/Endpoints.jl` | `endpoint_registry()` and the model builder, read from `GdeltSDK` |
| `gdelt-mcp/src/Calls.jl` | `_read_table`, `_endpoint_read`, `_endpoint_tool` |
| `gdelt-mcp/src/catalog/News.jl`, `Television.jl`, `Files.jl`, `Lookup.jl`, `General.jl` | The tools, one file per area of the spec's table |
| `gdelt-mcp/src/Catalog.jl` | `SERVER_INSTRUCTIONS`, `build_gdelt_server` |
| `gdelt-mcp/README.md` | What the server does, how to register it, the tools |
| `.mcp.json`, `.codex/config.toml` | Registration for Claude Code and for Codex |
| `test/mcp.jl` | The tests, included by `test/runtests.jl` |

## Decisions

| # | Decision |
|---|---|
| 1 | `server_configuration(client::GdeltClient; downloads::String)` returns a `Dict{String,Any}` with the keys `"client"`, `"downloads"`, `"endpoints"` (filled by `build_gdelt_server`), and `"tables"` (the cache). The entry point passes `GdeltClient()` and `gdelt-mcp/downloads`. |
| 2 | The cache holds the tables of the last `8` requests, keyed by `GdeltSDK.url(client, model)`, each for `900` seconds. `_read_table` and `download_data` read through the cache. A GDELT file never changes, and a query result that is 15 minutes old is still the result that the first block came from. |
| 3 | The name of an endpoint is the type name without `MyGdelt` and `EndpointModel`, e.g. `DocArticleList`. The area of an endpoint is a short name for the abstract type that it extends, e.g. `doc` for `AbstractGdeltDocEndpointModel`; `Endpoints.jl` holds the table of the names. |
| 4 | A tool error for a `GdeltError` with status `429` reads: "GDELT is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes." Any other exception becomes a tool error with the text of the exception, as in the Kalshi server. |
| 5 | `get_events`, `get_mentions`, and `get_gkg` take `stamp` (14 digits, optional) and `translated` (default `false`). Without `stamp` the tool reads `MyGdeltLatestFilesEndpointModel` and takes the stamp of the newest file. Each also takes `columns` (optional list of column names), because a row of 61 columns fills a block after a few dozen rows. |
| 6 | `search_themes` takes `word`, reads `MyGdeltThemesLookupEndpointModel` through the cache, and returns the rows whose theme code contains `word`, ignoring case, most frequent first. |
| 7 | `download_data` takes `endpoint`, `arguments` (an object), and `file_name` (optional). The file is `gdelt-mcp/downloads/<safe name>.csv`; an existing file is not overwritten (`_new_file_path` adds a number). The result holds `path`, `rows`, `columns`, and `first_rows` (5 rows). |
| 8 | `.gitignore` gets `gdelt-mcp/downloads/`. |

## Tools

| Tool | Endpoint model | Arguments beyond `first_row` |
|---|---|---|
| `search_articles` | `MyGdeltDocArticleListEndpointModel` | the fields of the model |
| `get_coverage_timeline` | `MyGdeltDocTimelineVolumeEndpointModel` | the fields of the model |
| `get_tone_timeline` | `MyGdeltDocTimelineToneEndpointModel` | the fields of the model |
| `get_tone_chart` | `MyGdeltDocToneChartEndpointModel` | the fields of the model |
| `search_sentences` | `MyGdeltContextArticleListEndpointModel` | the fields of the model |
| `search_television` | `MyGdeltTelevisionClipGalleryEndpointModel` | the fields of the model |
| `list_television_stations` | `MyGdeltTelevisionStationDetailsEndpointModel` | none |
| `get_latest_files` | `MyGdeltLatestFilesEndpointModel` | `translated` |
| `get_events`, `get_mentions`, `get_gkg` | `MyGdeltEventsFileEndpointModel`, `MyGdeltMentionsFileEndpointModel`, `MyGdeltGkgFileEndpointModel` | decision 5 |
| `search_themes` | `MyGdeltThemesLookupEndpointModel` | `word` |
| `download_data` | any | decision 7 |
| `list_endpoints` | none | `area` (optional), `contains` (optional) |
| `describe_endpoint` | none | `endpoint` |
| `read_endpoint` | any | `endpoint`, `arguments` |

The description of each field in an input schema is the line of that field in the docstring of the model, as `_endpoint_entry` reads it in the Kalshi server.

---

### Task 1: The protocol, with no tools

**Files:**
- Create: `gdelt-mcp/src/GdeltMCP.jl`, `Types.jl`, `Factory.jl`, `Server.jl`, `Tools.jl`, `Utility.jl`, `Catalog.jl`, `gdelt-mcp/Include.jl`
- Test: `test/mcp.jl`, `test/runtests.jl`

**Interfaces:**
- Produces: `MyMCPToolModel`, `MyMCPServerModel`, `build(...)` for both, `process_message(server, line::String)::Union{Nothing,Dict{String,Any}}`, `serve(server; input, output)`, `server_configuration(client; downloads)`, `build_gdelt_server(configuration)::MyMCPServerModel`, the argument readers of `Tools.jl`, `_block(rows, key, first_row)`.

- [ ] **Step 1: Write the failing tests** in `test/mcp.jl`: `initialize` answers with the protocol version, the name `gdelt`, and the instructions; `tools/list` answers with a list; `ping` answers; a line that is not JSON answers with code `-32700`; an unknown method answers with `-32601`; a notification gets no answer; `_block` of 700 rows returns 300 rows with `next_first_row = 301`, and `first_row = 701` throws an `ArgumentError`; `_integer_argument` rejects `"ten"` and `0` by name; `_check_argument_names` rejects an unknown name by name; `serve` reads two lines from an `IOBuffer` and writes two answers.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `gdelt-mcp/Include.jl` not found.
- [ ] **Step 3: Copy and rename the protocol files** from `kalshi-mcp/src/`. Remove the credentials code, the cursor of `_block`, and the write helpers.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Add the protocol of the GDELT MCP server`.

### Task 2: The endpoints of the package, and the four general tools

**Files:**
- Create: `gdelt-mcp/src/Endpoints.jl`, `Calls.jl`, `catalog/General.jl`
- Modify: `gdelt-mcp/src/Catalog.jl`, `Utility.jl`, `.gitignore`
- Test: `test/mcp.jl`

**Interfaces:**
- Consumes: Task 1.
- Produces: `endpoint_registry()::Dict{String,Dict{String,Any}}`, `_find_endpoint`, `_endpoint_model(entry, arguments)`, `_endpoint_properties(entry)`, `_read_table(configuration, model, key, first_row)`, `_endpoint_read`, `_endpoint_tool`, the tools `list_endpoints`, `describe_endpoint`, `read_endpoint`, `download_data`.

- [ ] **Step 1: Write the failing tests:**
  - `endpoint_registry()` has one entry for every exported type that ends in `EndpointModel` and is concrete, and each entry has a description and an area.
  - `list_endpoints` with `area = "doc"` lists `DocArticleList`; `describe_endpoint` of `DocArticleList` lists `query` as required and `maxrecords` as an optional integer, each with a description.
  - `read_endpoint` of `DocArticleList` with `query = "inflation"` against the fixture server returns rows with the columns of the handler.
  - Review Focus 2: `read_endpoint` of `ThemesLookup` twice, with `first_row = 1` and `first_row = 2`; the fixture server was asked once, and the second result starts at the second row of the first.
  - Review Focus 1: the fixture server answers `429`; the result has `isError = true` and the text of decision 4.
  - Review Focus 3: `maxrecords = "ten"`, `first_row = 0`, and the argument `colour` each give a tool error that names the argument.
  - Review Focus 4: `download_data` with `file_name = "../../x"` writes one file, inside the downloads folder of the test; a second call writes a second file; the result holds 5 first rows.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `endpoint_registry` not defined.
- [ ] **Step 3: Write `Endpoints.jl`, `Calls.jl`, the cache, and `catalog/General.jl`.**
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Add the endpoint tools of the GDELT MCP server`.

### Task 3: The tools named for a task

**Files:**
- Create: `gdelt-mcp/src/catalog/News.jl`, `Television.jl`, `Files.jl`, `Lookup.jl`
- Modify: `gdelt-mcp/src/Catalog.jl` (the instructions, the tool list)
- Test: `test/mcp.jl`

**Interfaces:**
- Consumes: `_endpoint_tool`, `_endpoint_read`, `_read_table`, the cache.
- Produces: the 12 tools of the areas News, Television, Files, and Lookup.

- [ ] **Step 1: Write the failing tests:** `tools/list` names exactly the 16 tools of the spec's table; each of the 12 tools, called against the fixture server, returns rows; `get_gkg` without `stamp` asks the fixture server for the list of the newest files and then for the file that the list names; `get_gkg` with `columns = ["V2Themes"]` returns rows with that one column, and with the column `nope` a tool error that names the column; `search_themes` with `word = "econ"` returns only codes that contain `ECON`.
- [ ] **Step 2: Run the suite.** Expected: FAIL, 4 tools listed.
- [ ] **Step 3: Write the four catalog files and the instructions.** The instructions say what GDELT is, what each area holds, the query syntax of the DOC API in three lines, the paging, `download_data`, and that GDELT limits requests.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Add the news, television, file, and lookup tools`.

### Task 4: The entry point and the registration

**Files:**
- Create: `gdelt-mcp/server.jl`, `gdelt-mcp/README.md`, `.mcp.json`, `.codex/config.toml`
- Test: `test/mcp.jl`

- [ ] **Step 1: Write the failing test:** a subprocess runs `gdelt-mcp/server.jl`; the test writes `initialize` and `tools/list` to its standard input, reads two lines from its standard output, each of which parses as JSON, and the second names 16 tools; closing the input ends the process with exit code `0`. `.mcp.json` parses and names the start command.
- [ ] **Step 2: Run the suite.** Expected: FAIL, `gdelt-mcp/server.jl` not found.
- [ ] **Step 3: Write the entry point, the two registration files, and the README.**
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: By hand, against GDELT:** start the server, send `tools/call` for `get_latest_files` and for `get_gkg` with `columns = ["V2Themes"]`. Expected: rows from the data host, which is not rate-limited.
- [ ] **Step 6: Commit** `Add the entry point and the registration of the GDELT MCP server`.
