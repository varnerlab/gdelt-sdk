# =============================================================================
# GDELT MCP server: the configuration, the tables that the server keeps, and the files
# =============================================================================
# The functions that build the configuration of the server, keep the tables of
# the last requests, so that the next block of a long table needs no second
# request to GDELT, turn an error into the text of a tool error, and write a
# table to a CSV file.
# =============================================================================

# the server keeps the tables of its last requests: this many tables, each for this many seconds. A GDELT file
# never changes, and the answer to a query of 15 minutes ago is still the answer that the first block came from.
# A list of the files of a dataset grows when GDELT publishes a file, so the server keeps a list for one minute -
const MAX_KEPT_TABLES = 8;
const KEPT_TABLE_SECONDS = 900.0;
const KEPT_LIST_SECONDS = 60.0;

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# Reduce the name of a file to letters, digits, the hyphen, and the underscore. Any other character becomes an
# underscore, so the name cannot point to another folder -
function _safe_file_name(name::String)::String

    safe = replace(name, r"[^A-Za-z0-9_-]" => "_");
    if (isempty(safe) == true)
        safe = "file";
    end
    return safe;
end

# The path of a new file in a folder: the name, the time now, and the extension, e.g., gkgfile-20261212-153000.csv.
# The folder is made when it is absent. A path that is taken gets a number added, so a file is never overwritten -
function _new_file_path(folder::String, name::String, extension::String)::String

    # the folder itself must not be a link to another place -
    if (islink(folder) == true)
        throw(ArgumentError("the folder $(folder) is a link to another folder. Name a real folder."));
    end
    mkpath(folder);

    # the first free path -
    stamp = Dates.format(Dates.now(), "yyyymmdd-HHMMSS");
    base = "$(_safe_file_name(name))-$(stamp)";
    path = joinpath(folder, "$(base).$(extension)");
    counter = 1;
    while (ispath(path) == true || islink(path) == true)
        counter = counter + 1;
        path = joinpath(folder, "$(base)-$(counter).$(extension)");
    end
    return path;
end

# One value of a table as a CSV field. A missing value is an empty field. A field that holds a comma, a double
# quote, or a line break goes inside double quotes, with each double quote written twice -
function _csv_field(value)::String

    if (ismissing(value) == true || isnothing(value) == true)
        return "";
    end
    text = string(value);
    if (occursin(',', text) == true || occursin('"', text) == true || occursin('\n', text) == true ||
        occursin('\r', text) == true)
        return "\"" * replace(text, "\"" => "\"\"") * "\"";
    end
    return text;
end

# Write a table to a CSV file: one line of column names, and one line for each row -
function _write_csv(path::String, df::DataFrames.DataFrame)::Nothing

    columns = names(df);
    file = open(path, "w");
    try
        # the line of column names -
        fields = Array{String,1}();
        for column ∈ columns
            push!(fields, _csv_field(column));
        end
        println(file, join(fields, ","));

        # one line for each row -
        for i ∈ 1:DataFrames.nrow(df)
            fields = Array{String,1}();
            for column ∈ columns
                push!(fields, _csv_field(df[i, column]));
            end
            println(file, join(fields, ","));
        end
    finally
        close(file);
    end
    return nothing;
end

# The table that the server keeps for the address of a request, or nothing when the server keeps no table for
# the address, or keeps one that is older than seconds -
function _kept_table(configuration::AbstractDict, address::String;
    seconds::Float64 = KEPT_TABLE_SECONDS)::Union{Nothing,DataFrames.DataFrame}

    tables = configuration["tables"];
    for i ∈ eachindex(tables)
        (kept_address, kept_time, table) = tables[i];
        if (kept_address == address)
            if (time() - kept_time > seconds)
                deleteat!(tables, i);
                return nothing;
            end
            return table;
        end
    end
    return nothing;
end

# Keep the table of the request to an address. The newest table is the last of the list, and the oldest table
# goes when the list holds more than MAX_KEPT_TABLES tables -
function _keep_table!(configuration::AbstractDict, address::String, table::DataFrames.DataFrame)::Nothing

    tables = configuration["tables"];
    for i ∈ eachindex(tables)
        if (tables[i][1] == address)
            deleteat!(tables, i);
            break;
        end
    end
    push!(tables, (address, time(), table));
    while (length(tables) > MAX_KEPT_TABLES)
        popfirst!(tables);
    end
    return nothing;
end

# The text of a tool error. GDELT limits the requests of one computer to its query APIs, and answers a request
# over the limit with HTTP 429: the text says what to do. Any other error is its own message -
function _error_text(exception)::String

    if (isa(exception, GdeltSDK.GdeltError) == true && exception.status == 429)
        return "GDELT is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes.";
    end
    return sprint(showerror, exception);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    downloads_path(root::String) -> String

The folder where the `download_data` tool writes its CSV files: the folder that the environment variable
`GDELT_MCP_DOWNLOADS` names, or the `downloads` folder under `root` when the variable is not set or is empty.

### Arguments
- `root::String`: the folder of the server, `gdelt-mcp` in the repository.

### Returns
- `String`: the path of the downloads folder. The folder is made at the first download.
"""
function downloads_path(root::String)::String

    folder = get(ENV, "GDELT_MCP_DOWNLOADS", "");
    if (isempty(folder) == true)
        return joinpath(root, "downloads");
    end
    return folder;
end

"""
    server_configuration(client::GdeltSDK.GdeltClient; downloads::String) -> Dict{String,Any}

Build the configuration of the server: the settings that the tool handlers need. The server passes the
configuration to each handler, and never sends the configuration to a client.

### Arguments
- `client::GdeltSDK.GdeltClient`: the client that makes every request of the server. One client for the whole
  server keeps the pacing of the client, 5 seconds between two requests to the query APIs, across tool calls.
- `downloads::String`: the folder where `download_data` writes its CSV files. The folder is made at the first download.

### Returns
- `Dict{String,Any}`: the configuration, with the keys `"client"`, `"downloads"`, and `"tables"`, the tables of
  the last requests. The `build_gdelt_server(...)` function adds the key `"endpoints"`.
"""
function server_configuration(client::GdeltSDK.GdeltClient; downloads::String)::Dict{String,Any}

    configuration = Dict{String,Any}();
    configuration["client"] = client;
    configuration["downloads"] = downloads;
    configuration["tables"] = Array{Tuple{String,Float64,DataFrames.DataFrame},1}();
    return configuration;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
