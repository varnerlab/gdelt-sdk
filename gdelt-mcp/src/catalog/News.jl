# =============================================================================
# GDELT MCP server: the tools that search the news
# =============================================================================
# The handlers of the tools that read the DOC 2.0 API and the Context 2.0 API,
# followed by _add_news_tools!(...), which lists each tool's name, description,
# input schema, and handler. Each tool reads one endpoint, and its arguments
# are the fields of that endpoint.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# search_articles: the news articles that match a query -
function _search_articles(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "DocArticleList", "articles");
end

# get_coverage_timeline: how much of the news matches a query, over time -
function _get_coverage_timeline(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "DocTimelineVolume", "points");
end

# get_tone_timeline: the average tone of the news that matches a query, over time -
function _get_tone_timeline(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "DocTimelineTone", "points");
end

# get_tone_chart: how many of the matching articles have each tone -
function _get_tone_chart(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "DocToneChart", "bins");
end

# search_sentences: the articles with a sentence that matches a query, one matching sentence per article -
function _search_sentences(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "ContextArticleList", "sentences");
end

# Add the news tools to the list of tools -
function _add_news_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    push!(tools, _endpoint_tool(endpoints, "search_articles",
        "Search the news that GDELT monitors for the articles that match a query. Returns one row per article: " *
        "its address, its title, the time GDELT saw it, its domain, its language, and its source country. The query " *
        "takes keywords, \"quoted phrases\", (a OR b), and operators such as sourcecountry:, sourcelang:, domain:, " *
        "and theme:.", "DocArticleList", _search_articles));

    push!(tools, _endpoint_tool(endpoints, "get_coverage_timeline",
        "How much of the news of the world matches a query, over time: one row per time step, with the share of " *
        "all the articles that GDELT monitored in that step, in percent. Use this tool to see when a topic rose " *
        "and fell.", "DocTimelineVolume", _get_coverage_timeline));

    push!(tools, _endpoint_tool(endpoints, "get_tone_timeline",
        "The average tone of the news that matches a query, over time: one row per time step. A tone above 0 is " *
        "positive, and a tone below 0 is negative.", "DocTimelineTone", _get_tone_timeline));

    push!(tools, _endpoint_tool(endpoints, "get_tone_chart",
        "How the tone of the articles that match a query is spread: one row per tone, from very negative to very " *
        "positive, with the number of articles of that tone and some of those articles.",
        "DocToneChart", _get_tone_chart));

    push!(tools, _endpoint_tool(endpoints, "search_sentences",
        "Search the sentences of the news articles of the last 72 hours. Returns one row per article that holds a " *
        "matching sentence, with one matching sentence of the article and the text around that sentence. GDELT " *
        "returns at most one sentence per article. The words of the query must appear together in one sentence. " *
        "In search_articles they can appear anywhere in the article.",
        "ContextArticleList", _search_sentences));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
