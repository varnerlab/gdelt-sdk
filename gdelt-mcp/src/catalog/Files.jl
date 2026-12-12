# =============================================================================
# GDELT MCP server: the tools that read the GDELT 2.0 files
# =============================================================================
# GDELT publishes three files every 15 minutes: the events, the mentions of the
# events, and the Global Knowledge Graph (GKG). This file holds the handlers of
# the tools that read the list of the newest files and the rows of one file,
# followed by _add_files_tools!(...), which lists each tool's name, description,
# input schema, and handler.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# get_latest_files: the newest events, mentions, and GKG files -
function _get_latest_files(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _endpoint_read(arguments, configuration, "LatestFiles", "files");
end

# Read the columns argument of a call: a list of the names of columns of a table. Without the argument, the
# list is every column of the table. A name that is not a column is an error that lists the columns -
function _columns_argument(arguments::AbstractDict, table_columns::Array{String,1})::Array{String,1}

    if (_is_given(arguments, "columns") == false)
        return table_columns;
    end
    value = arguments["columns"];
    if (isa(value, AbstractVector) == false || isempty(value) == true)
        throw(ArgumentError("the columns must be a list of column names, e.g., [\"V2Themes\"]"));
    end
    columns = Array{String,1}();
    for item ∈ value
        if (isa(item, AbstractString) == false)
            throw(ArgumentError("each entry of columns must be the name of a column, as text"));
        end
        if ((item in table_columns) == false)
            throw(ArgumentError("$(item) is not a column of this table. The columns are: $(join(table_columns, ", "))"));
        end
        push!(columns, String(item));
    end
    return columns;
end

# The stamp of the newest file of GDELT's list of the newest files: the 14 digits that the name of each file of
# the list starts with -
function _newest_stamp(configuration::AbstractDict, translated::Bool)::String

    entry = _find_endpoint(configuration, "LatestFiles");
    model = _endpoint_model(entry, Dict{String,Any}("translated" => translated));
    files = _table(configuration, model);
    if (DataFrames.nrow(files) == 0)
        throw(ArgumentError("GDELT's list of the newest files is empty. Give the stamp of a file."));
    end
    return String(first(files[1, "name"], 14));
end

# Run a tool that reads the rows of one GDELT 2.0 file: the file of the stamp, or the newest file. The columns
# argument keeps the named columns, because a row of every column is long -
function _file_read(arguments::AbstractDict, configuration::AbstractDict, endpoint::String, key::String)::Dict{String,Any}

    _check_argument_names(arguments, ["stamp", "translated", "columns", "first_row"]);
    stamp = _text_argument(arguments, "stamp");
    translated = _boolean_argument(arguments, "translated"; default = false);
    first_row = _first_row_argument(arguments);

    # the endpoint model checks the stamp before any request is made -
    entry = _find_endpoint(configuration, endpoint);
    if (isnothing(stamp) == true)
        stamp = _newest_stamp(configuration, translated);
    end
    model = _endpoint_model(entry, Dict{String,Any}("stamp" => stamp, "translated" => translated));

    # the table of the file, and the columns that the call asks for -
    table = _table(configuration, model);
    table_columns = names(table);
    columns = _columns_argument(arguments, table_columns);

    result = _block(table, key, first_row; columns = columns);
    result["stamp"] = stamp;

    # the next block names the stamp: a call without a stamp reads the newest file, and GDELT publishes a newer
    # file every 15 minutes -
    if (result["truncated"] == true)
        result["advice"] = "This block holds rows $(first_row) to $(result["next_first_row"] - 1) of " *
            "$(result["total_rows"]) of the file $(stamp). For the next block, call the tool again with " *
            "stamp = \"$(stamp)\", the same translated and columns, and first_row = $(result["next_first_row"]). " *
            "To save every row to a CSV file, use download_data with the endpoint $(endpoint) and the same stamp.";
    end
    result["columns"] = table_columns;
    return result;
end

# get_events: the events of one quarter hour -
function _get_events(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _file_read(arguments, configuration, "EventsFile", "events");
end

# get_mentions: the mentions of events in the articles of one quarter hour -
function _get_mentions(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _file_read(arguments, configuration, "MentionsFile", "mentions");
end

# get_gkg: the Global Knowledge Graph records of the articles of one quarter hour -
function _get_gkg(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    return _file_read(arguments, configuration, "GkgFile", "records");
end

# The input schema of a tool that reads the rows of one GDELT 2.0 file. The example names two columns of the file -
function _file_schema(example::String)::Dict{String,Any}

    properties = Dict{String,Any}();
    properties["stamp"] = _property("string", "The quarter hour of the file, as 14 digits yyyymmddHHMMSS in UTC, e.g., " *
        "20261212141500. The minutes are 00, 15, 30, or 45. The default is the newest file.");
    properties["translated"] = _property("boolean", "true reads the file of the articles that GDELT translated into " *
        "English. The default is false, the file of the articles in English.");
    properties["columns"] = _property("array", "The columns to return, e.g., $(example). The default is every column. " *
        "A row of every column is long, so name the columns that you need. Each result lists every column of the " *
        "file under columns.");
    properties["columns"]["items"] = Dict{String,Any}("type" => "string");
    properties["first_row"] = _first_row_property();
    return _input_schema(properties, String[]);
end

# Add the file tools to the list of tools -
function _add_files_tools!(tools::Array{MyMCPToolModel,1}, endpoints::AbstractDict)::Nothing

    push!(tools, _endpoint_tool(endpoints, "get_latest_files",
        "List the newest GDELT 2.0 files: the events file, the mentions file, and the GKG file of the newest quarter " *
        "hour, each with its time, its address, its size in bytes, and its MD5 hash. GDELT publishes the three " *
        "files every 15 minutes.", "LatestFiles", _get_latest_files));

    push!(tools, build(MyMCPToolModel, (name = "get_events",
        description = "Read the events of one quarter hour from the GDELT 2.0 event database: one row per event " *
            "that GDELT found in the news, with the two actors, the CAMEO code of what happened, the Goldstein scale, " *
            "the tone, the place, and the address of the first article. A row has 61 columns.",
        inputschema = _file_schema("[\"SQLDATE\", \"Actor1Name\", \"Actor2Name\", \"EventCode\", \"SOURCEURL\"]"),
        handler = _get_events)));

    push!(tools, build(MyMCPToolModel, (name = "get_mentions",
        description = "Read the mentions of one quarter hour from the GDELT 2.0 event database: one row for each " *
            "time that an article mentions an event, with the identifier of the event, the article, and where in the " *
            "article the event is mentioned. A row has 16 columns.",
        inputschema = _file_schema("[\"GLOBALEVENTID\", \"MentionSourceName\", \"MentionIdentifier\"]"),
        handler = _get_mentions)));

    push!(tools, build(MyMCPToolModel, (name = "get_gkg",
        description = "Read the Global Knowledge Graph (GKG) records of one quarter hour: one row per news article, " *
            "with the themes, people, organizations, places, and tone that GDELT found in the article. A row has 27 " *
            "columns, and some hold long lists. The search_themes tool explains the theme codes.",
        inputschema = _file_schema("[\"DocumentIdentifier\", \"V2Themes\", \"V2Tone\"]"),
        handler = _get_gkg)));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
