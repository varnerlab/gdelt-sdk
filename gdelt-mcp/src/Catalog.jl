# =============================================================================
# GDELT MCP server: the catalog of tools
# =============================================================================
# The tools are in src/catalog/, one file for each area of GDELT. This file
# holds the instructions of the server and build_gdelt_server(...), which
# collects the tools of every file.
# =============================================================================

# the instructions that the server sends to the host, which can pass them to its language model -
const SERVER_INSTRUCTIONS = """
Tools for GDELT, the Global Database of Events, Language, and Tone, which monitors the print, web, and television
news of the world. The server reads GDELT. It changes nothing, and it needs no account.
News: search_articles lists the articles that match a query, get_coverage_timeline and get_tone_timeline follow a
query over time, get_tone_chart shows the spread of its tone, and search_sentences searches the sentences of the
articles of the last 72 hours and returns at most one sentence per article.
A query is keywords, "a quoted phrase", or (a OR b), with operators such as sourcecountry:US, sourcelang:spanish,
domain:reuters.com, theme:ECON_INFLATION, and tone<-5. A minus sign before a word excludes the articles that
hold the word: inflation -china.
A time window is a timespan, e.g., 1d, 2w, or 3months, or a startdatetime and an enddatetime, each 14 digits
yyyymmddHHMMSS in UTC.
Television: search_television searches the closed captions of television news. Name a station in its query,
e.g., inflation station:CNN. list_television_stations lists the stations. On 2026-12-12 the newest broadcast that
search_television reached was of 2024-10-10, so set a startdatetime and an enddatetime on or before that day.
Files: every 15 minutes GDELT publishes the events, the mentions of the events, and the Global Knowledge Graph (GKG)
records of the news of that quarter hour. get_latest_files lists the newest three files, and get_events,
get_mentions, and get_gkg read the rows of one file. search_themes finds the theme codes of the GKG.
Every endpoint of the GDELT SDK can be called, including the GDELT 1.0 files, the graph datasets, and the ngram
datasets: list_endpoints finds an endpoint, describe_endpoint lists its arguments, and read_endpoint calls it.
A long result comes in blocks. When a result says truncated = true, call the tool again with first_row set to its
next_first_row. download_data saves a whole table to a CSV file and returns the path of the file.
GDELT limits how often one computer calls its query APIs, which the news and television tools read. The server
waits 5 seconds between two requests to the query APIs, and a request that GDELT still refuses (HTTP 429) returns
an error that says to call the tool again in a few minutes. The file tools and search_themes are not limited.""";

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    build_gdelt_server(configuration::Dict{String,Any}) -> MyMCPServerModel

Build the GDELT server: its identity, its instructions, and its tools. The function reads the endpoints of the
SDK with `endpoint_registry()`, stores them in the configuration under the key `"endpoints"`, and lets each file
in `src/catalog/` add the tools of its area.

### Arguments
- `configuration::Dict{String,Any}`: the configuration from `server_configuration(...)`.

### Returns
- `MyMCPServerModel`: the server, ready for `serve(...)`.
"""
function build_gdelt_server(configuration::Dict{String,Any})::MyMCPServerModel

    # the endpoints of the SDK, which the tools look up by name -
    endpoints = endpoint_registry();
    configuration["endpoints"] = endpoints;

    # collect the tools of each area -
    tools = Array{MyMCPToolModel,1}();
    _add_news_tools!(tools, endpoints);
    _add_television_tools!(tools, endpoints);
    _add_files_tools!(tools, endpoints);
    _add_lookup_tools!(tools);
    _add_general_tools!(tools);

    # build the server -
    server = build(MyMCPServerModel, (name = "gdelt", version = "0.1.0", instructions = SERVER_INSTRUCTIONS,
        tools = tools, configuration = configuration));
    return server;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
