# The GDELT Server
This folder holds a [Model Context Protocol (MCP)](https://modelcontextprotocol.io) server that connects an AI assistant, either the [Claude Code command-line tool](https://code.claude.com/docs/en/overview) or the [Codex command-line tool](https://developers.openai.com/codex/cli), to [GDELT](https://www.gdeltproject.org), the Global Database of Events, Language, and Tone. With the server connected, you ask the assistant in plain English to search the news, to follow a topic over time, to search television news, and to read the GDELT 2.0 event, mention, and Global Knowledge Graph (GKG) files. The server calls GDELT through the GdeltSDK package of this repository. The server reads GDELT, changes nothing, and needs no account.

___

## Setup
1. __Install the packages.__ Open a terminal in the repository folder, the folder that holds this `gdelt-mcp` folder, and run `julia --project=. -e 'using Pkg; Pkg.instantiate()'` once, so that the server starts without a download.
2. __Install an assistant.__ Install the Claude Code or the Codex command-line tool. Claude Code needs a Claude plan or a Claude Console account. Codex needs a ChatGPT plan or an OpenAI API key.

Open a terminal in the repository folder, and start your assistant:

* __Claude Code:__ Run `claude`. Claude Code finds the `gdelt` server in the repository's `.mcp.json` file and asks whether to use it. Choose __Use this MCP server__, and type `/mcp` to check that the server is connected.
* __Codex:__ Run `codex`. If Codex asks whether to trust the repository folder, answer yes, so that Codex reads the repository's `.codex/config.toml` file. Type `/mcp` to check that the server is connected.

Then ask the assistant a question, e.g., "Which GDELT 2.0 files are the newest, and which news sources are in the first 20 rows of the newest GKG file?"

___

## The Tools
The server offers 16 tools.

| Area | Tools | What they do |
|---|---|---|
| News | `search_articles`, `get_coverage_timeline`, `get_tone_timeline`, `get_tone_chart`, `search_sentences` | Search news articles and their sentences, and follow the volume and the tone of a query over time. |
| Television | `search_television`, `list_television_stations` | Search the closed captions of television news, and list the stations. |
| Files | `get_latest_files`, `get_events`, `get_mentions`, `get_gkg` | List the newest GDELT 2.0 files, and read the rows of an events, mentions, or GKG file. |
| Themes | `search_themes` | Finds the GKG theme codes that hold a word. |
| Download | `download_data` | Saves the whole table of any endpoint to a CSV file. |
| Every endpoint | `list_endpoints`, `describe_endpoint`, `read_endpoint` | Find, describe, and call any of the 80 endpoints of the GdeltSDK package. |

### Files
GDELT publishes three files every 15 minutes: the events that GDELT found in the news of that quarter hour, the mentions of the events, and the GKG records of the articles. Each file has a stamp, the 14 digits `yyyymmddHHMMSS` of its quarter hour in UTC, e.g., `20261212141500`.

The `get_events`, `get_mentions`, and `get_gkg` tools read the file of a stamp. Without a stamp, each of the three tools reads the newest file that the `get_latest_files` tool lists. A row of a GKG file has 27 columns, and some columns hold long lists, so the assistant names the columns that it needs in the `columns` argument.

### Every endpoint
The tools named for a task cover the common jobs. The other endpoints of the GdeltSDK package, e.g., the GDELT 1.0 files, the graph datasets, and the ngram datasets, are reached in three steps: the `list_endpoints` tool finds an endpoint by its area or by a word, the `describe_endpoint` tool lists its arguments, and the `read_endpoint` tool calls it. The server reads the list of endpoints from the GdeltSDK package when it starts, so an endpoint that is added to the package is offered by the server with no change to the server.

### Long results
A long table comes back in blocks of at most 300 rows, and fewer when the rows are long. A result that has more rows says so, and the assistant calls the tool again for the next block. The server keeps the tables of its last 8 requests for 15 minutes, so the next block of a table asks GDELT for nothing. The server keeps a list of files, e.g., the table of the `get_latest_files` tool, for 1 minute, because GDELT adds files to the list.

To get a whole table at once, ask the assistant to download it. The `download_data` tool saves the table to a CSV file in `gdelt-mcp/downloads/`, and shows the assistant the path of the file and the first 5 rows, with each value cut to 200 characters. To save the files in another folder, set the environment variable `GDELT_MCP_DOWNLOADS` to that folder before you start the assistant, e.g., `GDELT_MCP_DOWNLOADS=~/gdelt-downloads claude`. Git ignores the `gdelt-mcp/downloads/` folder.

___

## The Request Limit of GDELT
GDELT limits how often one computer calls its query APIs, the host `api.gdeltproject.org`. The News and Television tools call that host. The `list_endpoints` tool marks each endpoint of that host with `limited = true`. The server waits 5 seconds between two requests to that host, and tries a request that GDELT refuses three more times, after 15, 30, and 60 seconds. A request that GDELT still refuses returns the error "GDELT is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes."

GDELT does not limit requests for its files and its lookup tables, the host `data.gdeltproject.org`. The Files and Themes tools call that host.

___

## Tests
The tests of the server are in `test/mcp.jl`, and they run with the tests of the package: `julia --project=. -e 'using Pkg; Pkg.test()'`. Every test runs offline, against a server on your computer in place of GDELT.
