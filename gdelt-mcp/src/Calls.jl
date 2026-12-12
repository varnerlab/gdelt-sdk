# =============================================================================
# GDELT MCP server: how every tool calls GDELT
# =============================================================================
# Every tool reads GDELT in the same way: the tool builds an endpoint model,
# the server asks the SDK for the table of the endpoint, unless the server
# already keeps that table from an earlier call, and the tool returns one block
# of the rows.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# The table of an endpoint. The server keeps the tables of its last calls, each under the address of the request
# and the fields of the endpoint model, so the next block of a long table, and a download that follows a read,
# ask GDELT for nothing -
function _table(configuration::AbstractDict, model::GdeltSDK.AbstractGdeltEndpointModel)::DataFrames.DataFrame

    client = _client(configuration);
    key = _table_key(client, model);

    # a list of files grows when GDELT publishes a file, so the server keeps a list for a shorter time -
    seconds = KEPT_TABLE_SECONDS;
    if (isa(model, GdeltSDK.AbstractGdeltFileListEndpointModel) == true)
        seconds = KEPT_LIST_SECONDS;
    end
    table = _kept_table(configuration, key; seconds = seconds);
    if (isnothing(table) == true)
        table = GdeltSDK.api(client, model);
        _keep_table!(configuration, key, table);
    end
    return table;
end

# Call an endpoint, and return one block of its table -
function _read_table(configuration::AbstractDict, model::GdeltSDK.AbstractGdeltEndpointModel, key::String,
    first_row::Int64)::Dict{String,Any}

    return _block(_table(configuration, model), key, first_row);
end

# Run a tool that reads one endpoint. The arguments of the tool are the fields of the endpoint, and first_row,
# the row where the block starts. An argument that the call leaves out takes its value from the defaults -
function _endpoint_read(arguments::AbstractDict, configuration::AbstractDict, endpoint::String, key::String;
    defaults::Dict{String,Any} = Dict{String,Any}())::Dict{String,Any}

    entry = _find_endpoint(configuration, endpoint);

    # first_row is an argument of the server. Every other argument is a field of the endpoint -
    first_row = _first_row_argument(arguments);
    fields = Dict{String,Any}();
    for (name, value) ∈ arguments
        if (name != "first_row")
            fields[name] = value;
        end
    end
    for (name, value) ∈ defaults
        if (_is_given(fields, name) == false)
            fields[name] = value;
        end
    end

    model = _endpoint_model(entry, fields);
    return _read_table(configuration, model, key, first_row);
end

# Build a tool that reads one endpoint. The input schema of the tool lists the fields of the endpoint, with the
# descriptions from the SDK, and first_row -
function _endpoint_tool(endpoints::AbstractDict, name::String, description::String, endpoint::String,
    handler::Function)::MyMCPToolModel

    (properties, required) = _endpoint_properties(endpoints[endpoint]);
    properties["first_row"] = _first_row_property();
    return build(MyMCPToolModel, (name = name, description = description,
        inputschema = _input_schema(properties, required), handler = handler));
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
