# =============================================================================
# GDELT MCP server: what every tool needs
# =============================================================================
# Every tool of the server works in the same three steps:
#
#   1. check the arguments of the call, and read them into Julia values,
#   2. call GDELT through the GDELT SDK, which returns a DataFrame (a table), and
#   3. turn the table into rows of JSON values that the language model reads.
#
# This file holds the helpers of the three steps and the helpers that write the
# input schema of a tool. The tools themselves are in src/catalog/.
# =============================================================================

# a language model reads the whole result of a tool, so the server returns a long table in blocks. A block ends
# at whichever limit comes first -
const MAX_ROWS = 300; # the most rows in one block
const MAX_RESULT_CHARACTERS = 50000; # the most characters of JSON text in the rows of one block

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# The GDELT client of the server. Every tool call uses this one client, so the pacing of the client, 5 seconds
# between two requests to the query APIs, holds across tool calls -
function _client(configuration::AbstractDict)::GdeltSDK.GdeltClient

    return configuration["client"];
end

# Check that every argument of a call is one that the tool takes. A wrong name is a tool execution error, and the
# language model can read the message -
function _check_argument_names(arguments::AbstractDict, allowed::Array{String,1})::Nothing

    for key ∈ keys(arguments)
        if ((key in allowed) == false)
            if (isempty(allowed) == true)
                throw(ArgumentError("unknown argument: $(key). This tool takes no arguments"));
            end
            throw(ArgumentError("unknown argument: $(key). The arguments of this tool are: $(join(allowed, ", "))"));
        end
    end
    return nothing;
end

# Is an argument given? An argument whose value is null counts as not given -
function _is_given(arguments::AbstractDict, name::String)::Bool

    return (haskey(arguments, name) == true && isnothing(arguments[name]) == false);
end

# Read a text argument. A required argument that is missing is an error. An optional one gets its default -
function _text_argument(arguments::AbstractDict, name::String; required::Bool = false,
    default::Union{Nothing,String} = nothing)::Union{Nothing,String}

    if (_is_given(arguments, name) == false)
        if (required == true)
            throw(ArgumentError("the $(name) argument is required"));
        end
        return default;
    end
    value = arguments[name];
    if (isa(value, AbstractString) == false)
        throw(ArgumentError("the $(name) must be text"));
    end
    return String(value);
end

# Read a whole-number argument with a range. A required argument that is missing is an error. An optional one
# gets its default -
function _integer_argument(arguments::AbstractDict, name::String, smallest::Int64, largest::Int64;
    required::Bool = false, default::Union{Nothing,Int64} = nothing)::Union{Nothing,Int64}

    if (_is_given(arguments, name) == false)
        if (required == true)
            throw(ArgumentError("the $(name) argument is required"));
        end
        return default;
    end
    value = arguments[name];
    if (isa(value, Integer) == false || isa(value, Bool) == true)
        throw(ArgumentError("the $(name) must be a whole number"));
    end
    if (value < smallest || value > largest)
        throw(ArgumentError("the $(name) must be between $(smallest) and $(largest)"));
    end
    return Int64(value);
end

# Read a true or false argument. A missing argument gets its default -
function _boolean_argument(arguments::AbstractDict, name::String;
    default::Union{Nothing,Bool} = nothing)::Union{Nothing,Bool}

    if (_is_given(arguments, name) == false)
        return default;
    end
    value = arguments[name];
    if (isa(value, Bool) == false)
        throw(ArgumentError("the $(name) must be true or false"));
    end
    return value;
end

# Read a text argument that must be one of a list of values. The error message lists the allowed values -
function _choice_argument(arguments::AbstractDict, name::String, allowed::Array{String,1};
    default::Union{Nothing,String} = nothing, required::Bool = false)::Union{Nothing,String}

    value = _text_argument(arguments, name; required = required, default = default);
    if (isnothing(value) == true)
        return nothing;
    end
    if ((value in allowed) == false)
        throw(ArgumentError("the $(name) must be one of: $(join(allowed, ", "))"));
    end
    return value;
end

# Read an argument that is a JSON object, e.g., the arguments of an endpoint. A missing argument is an empty object -
function _object_argument(arguments::AbstractDict, name::String)::Dict{String,Any}

    if (_is_given(arguments, name) == false)
        return Dict{String,Any}();
    end
    value = arguments[name];
    if (isa(value, AbstractDict) == false)
        throw(ArgumentError("the $(name) must be a JSON object, e.g., {\"query\": \"inflation\"}"));
    end
    return Dict{String,Any}(value);
end

# Turn one value of a result into a JSON value: a number, text, true or false, null, a list, or an object. A time
# becomes text -
function _json_value(value)

    if (isnothing(value) == true || ismissing(value) == true)
        return nothing;
    elseif (isa(value, Bool) == true || isa(value, AbstractString) == true)
        return value;
    elseif (isa(value, AbstractFloat) == true)
        if (isfinite(value) == false)
            return nothing; # JSON has no NaN or Inf
        end
        return value;
    elseif (isa(value, Number) == true)
        return value;
    elseif (isa(value, AbstractDict) == true)
        object = Dict{String,Any}();
        for (key, item) ∈ value
            object[string(key)] = _json_value(item);
        end
        return object;
    elseif (isa(value, AbstractVector) == true)
        list = Array{Any,1}();
        for item ∈ value
            push!(list, _json_value(item));
        end
        return list;
    end
    return string(value); # a time, a symbol, or anything else, as text
end

# The rows first to last of a table from the GDELT SDK: one dictionary for each row, keyed by the names of the
# columns that are asked for -
function _rows(df::DataFrames.DataFrame, first::Int64, last::Int64, columns::Array{String,1})::Array{Dict{String,Any},1}

    rows = Array{Dict{String,Any},1}();
    for i ∈ first:last
        row = Dict{String,Any}();
        for column ∈ columns
            row[column] = _json_value(df[i, column]);
        end
        push!(rows, row);
    end
    return rows;
end

# Every row of a table from the GDELT SDK, with every column -
function _rows(df::DataFrames.DataFrame)::Array{Dict{String,Any},1}
    return _rows(df, 1, DataFrames.nrow(df), names(df));
end

# One block of a list of rows. The block starts at the row first_row, and it ends at the last row, after
# MAX_ROWS rows, or before the row that would take the JSON text of the block past MAX_RESULT_CHARACTERS,
# whichever comes first. A block of a list that has rows always holds at least one row. When rows remain, the
# result says where the next block starts. The rows can be a part of a longer list: total is the number of rows
# of the whole list, and offset is the number of rows of the whole list before the first row that is given -
function _block(rows::Array{Dict{String,Any},1}, key::String, first_row::Int64; total::Int64 = length(rows),
    offset::Int64 = 0)::Dict{String,Any}

    # the block must start inside the list -
    if (total > 0 && first_row > total)
        throw(ArgumentError("first_row is $(first_row), and the result has $(total) rows"));
    end

    # add rows until one of the three limits. The row i of the whole list is the row i - offset that is given -
    block = Array{Dict{String,Any},1}();
    characters = 0;
    i = first_row;
    while (i <= total && i - offset <= length(rows) && length(block) < MAX_ROWS)
        row_characters = length(JSON.json(rows[i-offset]));
        if (isempty(block) == false && characters + row_characters > MAX_RESULT_CHARACTERS)
            break;
        end
        push!(block, rows[i-offset]);
        characters = characters + row_characters;
        i = i + 1;
    end

    # the block, and where it sits in the list -
    result = Dict{String,Any}();
    result[key] = block;
    result["count"] = length(block);
    result["total_rows"] = total;
    result["first_row"] = first_row;
    result["truncated"] = false;

    if (i <= total)

        # rows remain: say where the next block starts -
        result["truncated"] = true;
        result["next_first_row"] = i;
        result["advice"] = "This block holds rows $(first_row) to $(i - 1) of $(total). For the next block, call the " *
            "tool again with the same arguments and first_row = $(i). To save every row to a CSV file, use download_data.";
    end
    return result;
end

# One block of a table from the GDELT SDK, with the columns that are asked for. A block holds at most MAX_ROWS
# rows, so only the rows from first_row to first_row + MAX_ROWS - 1 become dictionaries, however long the table is -
function _block(table::DataFrames.DataFrame, key::String, first_row::Int64;
    columns::Array{String,1} = names(table))::Dict{String,Any}

    total = DataFrames.nrow(table);
    if (total > 0 && first_row > total)
        throw(ArgumentError("first_row is $(first_row), and the result has $(total) rows"));
    end
    last_row = min(total, first_row + MAX_ROWS - 1);
    rows = _rows(table, first_row, last_row, columns);
    return _block(rows, key, first_row; total = total, offset = first_row - 1);
end

# Read the first_row argument of a call: the row where the block starts. The default is the first row -
function _first_row_argument(arguments::AbstractDict)::Int64

    if (_is_given(arguments, "first_row") == false)
        return 1;
    end
    value = arguments["first_row"];
    if (isa(value, Integer) == false || isa(value, Bool) == true || value < 1)
        throw(ArgumentError("the first_row must be a whole number, 1 or more"));
    end
    return Int64(value);
end

# The input schema of a tool: an object with the given properties, of which some are required -
function _input_schema(properties::Dict{String,Any}, required::Array{String,1})::Dict{String,Any}

    schema = Dict{String,Any}();
    schema["type"] = "object";
    schema["properties"] = properties;
    schema["required"] = required;
    schema["additionalProperties"] = false; # the server rejects any other argument
    return schema;
end

# One property of an input schema: its JSON type and its description, and the allowed values of a text property -
function _property(type::String, description::String; allowed::Union{Nothing,Array{String,1}} = nothing)::Dict{String,Any}

    property = Dict{String,Any}();
    property["type"] = type;
    property["description"] = description;
    if (isnothing(allowed) == false)
        property["enum"] = allowed;
    end
    return property;
end

# The property of the first_row argument, which every tool that returns a table takes -
function _first_row_property()::Dict{String,Any}

    return _property("integer", "The row where the block starts. The default is 1. A long result comes in blocks: " *
        "when a result says truncated = true, call the tool again with first_row set to its next_first_row.");
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
