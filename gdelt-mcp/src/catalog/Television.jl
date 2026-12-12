# =============================================================================
# GDELT MCP server: the tools that search television news
# =============================================================================
# The handlers of the tools that read the TV 2.0 API, followed by
# _add_television_tools!(...), which lists each tool's name, description, input
# schema, and handler. Each tool reads one endpoint, and its arguments are the
# fields of that endpoint.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# search_television: the clips of television news whose closed captions match a query -
function _search_television(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "TelevisionClipGallery", "clips");
end

# list_television_stations: the stations of the Television News Archive -
function _list_television_stations(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "TelevisionStationDetails", "stations");
end

# Add the television tools to the list of tools -
function _add_television_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    push!(tools, _endpoint_tool(endpoints, "search_television",
        "Search the closed captions of television news in the Internet Archive's Television News Archive. Returns " *
        "one row per 15-second clip that matches the query: the station, the show, the time, the words that were " *
        "said, and a link to the clip. Name a station in the query, e.g., \"inflation station:CNN\". The " *
        "list_television_stations tool lists the stations. On 2026-12-12 the newest broadcast that this search " *
        "reached was of 2024-10-10, so set a startdatetime and an enddatetime on or before that day.",
        "TelevisionClipGallery", _search_television));

    push!(tools, _endpoint_tool(endpoints, "list_television_stations",
        "List the television stations that GDELT monitors: the identifier of each station for the station: " *
        "operator of search_television, its description, its market, its network, and the dates that the archive " *
        "holds.", "TelevisionStationDetails", _list_television_stations));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
