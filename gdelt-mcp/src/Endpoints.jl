# =============================================================================
# GDELT MCP server: the endpoints of the SDK
# =============================================================================
# The server reads the list of the GDELT endpoints from the SDK when it starts:
# one entry for each endpoint model that the SDK exports. An entry holds the
# name, the area, the path, and the fields of its endpoint, with the
# description of each field from the docstring of the endpoint model. When an
# endpoint model is added to the SDK, the server offers its endpoint with no
# change to the server.
#
# This file also holds the step from the JSON arguments of a tool call to an
# endpoint model: the server checks the names of the arguments, and the
# build(...) method of the SDK checks their values.
# =============================================================================

# the start and the end of the name of each endpoint model, e.g., MyGdeltDocArticleListEndpointModel. The name of
# the endpoint is the part between the two, e.g., DocArticleList -
const ENDPOINT_NAME_PREFIX = "MyGdelt";
const ENDPOINT_NAME_SUFFIX = "EndpointModel";

# the sentences that the docstring of most optional fields ends with. The input schema of a tool says which
# arguments are required, and `nothing` is a value of Julia, so the description of an argument leaves the
# sentences out. A docstring that says more about `nothing`, e.g., "Optional; `nothing` keeps the files up to the
# newest one.", keeps its sentence with the words of OPTIONAL_FIELD_START replaced by OPTIONAL_ARGUMENT_START -
const OPTIONAL_FIELD_SENTENCES = [" Optional; `nothing` leaves it out of the request.",
    " Optional; `nothing` and `false` leave it out of the request."];
const OPTIONAL_FIELD_START = "Optional; `nothing` ";
const OPTIONAL_ARGUMENT_START = "A call that leaves it out ";

# the words that the description of a field with a default holds. Such a field can be left out of a call -
const DEFAULT_FIELD_WORDS = "The default is";

# what the description of a time field says about the text of a time in a tool call -
const TIME_FIELD_SENTENCE = " In a tool call the time is text, e.g., \"2026-12-01T00:00:00\" or \"2026-12-01\".";

# the areas of the endpoints, each with the abstract type of the SDK that its endpoint models extend. The first
# abstract type that a model extends gives its area -
const ENDPOINT_AREAS = [
    ("doc", GdeltSDK.AbstractGdeltDocEndpointModel),               # the DOC 2.0 API: news articles, timelines, and images
    ("context", GdeltSDK.AbstractGdeltContextEndpointModel),       # the Context 2.0 API: sentences of news articles
    ("television", GdeltSDK.AbstractGdeltTelevisionEndpointModel), # the TV 2.0 and TV AI APIs
    ("geo", GdeltSDK.AbstractGdeltGeoEndpointModel),               # the GKG GeoJSON API
    ("filelist", GdeltSDK.AbstractGdeltFileListEndpointModel),     # the lists of the files of a dataset
    ("file", GdeltSDK.AbstractGdeltFileEndpointModel),             # the rows of one file of a dataset
    ("lookup", GdeltSDK.AbstractGdeltLookupEndpointModel)];        # the lookup tables: themes, countries, languages

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# The type of a field without its Nothing part: Union{Nothing,Int64} becomes Int64 -
function _field_kind(field_type::Type)::Type

    # a Union of two types holds them in its fields a and b -
    if (isa(field_type, Union) == true)
        if (field_type.a == Nothing)
            return field_type.b;
        end
        return field_type.a;
    end
    return field_type;
end

# The JSON Schema of a field, from its Julia type. A time is text in a tool call -
function _field_schema(kind::Type)::Dict{String,Any}

    schema = Dict{String,Any}();
    if (kind == String || kind == Dates.DateTime)
        schema["type"] = "string";
    elseif (kind == Bool)
        schema["type"] = "boolean";
    elseif (kind == Int64)
        schema["type"] = "integer";
    else
        throw(ArgumentError("the server has no JSON type for a field of the type $(kind)"));
    end
    return schema;
end

# The area of an endpoint model: the name of the first abstract type of ENDPOINT_AREAS that the model extends -
function _endpoint_area(model_type::Type)::String

    for (area, abstract_type) ∈ ENDPOINT_AREAS
        if (model_type <: abstract_type)
            return area;
        end
    end
    return "other";
end

# The docstring of an endpoint model, as the text that the module of the model holds for it. From Julia 1.13 on,
# the Docs.doc(...) function returns a docstring only when the REPL package is loaded, and the server does not
# load that package, so the server reads the text from the documentation table of the module -
function _docstring_text(model_type::Type)::String

    table = Base.Docs.meta(parentmodule(model_type));
    binding = Base.Docs.Binding(parentmodule(model_type), nameof(model_type));
    if (haskey(table, binding) == false)
        return "";
    end

    # a name holds one docstring for each signature that was documented. A type has one docstring -
    text = "";
    for (signature, docstring) ∈ table[binding].docs
        text = text * join(docstring.text) * "\n";
    end
    return text;
end

# The lines of a docstring, with each paragraph and each list item on one line. The text of a docstring breaks a
# long paragraph over several lines, and the server reads the path, the summary, and the description of a field
# each from one line -
function _docstring_lines(text::String)::Array{String,1}

    lines = Array{String,1}();
    for piece ∈ split(text, "\n")
        line = String(strip(piece));

        # a blank line, a heading, and a list item each start a new line. So does the text after a blank line
        # or a heading. Any other text continues the line before it -
        starts_new_line = false;
        if (isempty(line) == true || startswith(line, "- ") == true || startswith(line, "#") == true)
            starts_new_line = true;
        elseif (isempty(lines) == true || isempty(lines[end]) == true || startswith(lines[end], "#") == true)
            starts_new_line = true;
        end

        if (starts_new_line == true)
            push!(lines, line);
        else
            lines[end] = lines[end] * " " * line;
        end
    end
    return lines;
end

# The text of a docstring without the links of the documentation site: [`build`](@ref) becomes `build` -
function _plain_text(text::AbstractString)::String

    return replace(String(text), r"\[(`[^`]+`)\]\(@ref[^)]*\)" => s"\1");
end

# The entry of one endpoint model: what the server tells a client about the endpoint, and what the server needs
# to call it. The path and the summary come from the first paragraph of the docstring of the model, e.g.,
# "Endpoint model for the `ArtList` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`. This endpoint returns
# ...": the path is the first address after GET, and the summary is the paragraph without its first three
# words. The description of a field comes from its line in the Fields list of the docstring -
function _endpoint_entry(model_type::Type)::Dict{String,Any}

    type_name = string(nameof(model_type));
    lines = _docstring_lines(_docstring_text(model_type)); # the docstring of the model, one paragraph on each line

    # the path and the summary -
    path = "";
    summary = "";
    for line ∈ lines
        if (startswith(line, "Endpoint model for ") == false)
            continue;
        end
        found = match(r"`GET ([^` ]+)`", line);
        if (isnothing(found) == false)
            path = String(found.captures[1]);
            rest = line[length("Endpoint model for ")+1:end];
            summary = uppercasefirst(_plain_text(rest));
        end
        break;
    end
    if (isempty(path) == true)
        throw(ArgumentError("the docstring of $(type_name) does not name the path of its endpoint"));
    end

    # the fields, in the order of the model -
    fields = Array{Dict{String,Any},1}();
    for field_name ∈ fieldnames(model_type)
        field_type = fieldtype(model_type, field_name);
        kind = _field_kind(field_type);

        # the description: the text after the name and the type on the line of the field -
        description = "";
        start = "`$(field_name)::";
        for line ∈ lines
            position = findfirst(start, line);
            if (isnothing(position) == true)
                continue;
            end
            rest = line[last(position)+1:end];
            closing = findfirst("`: ", rest);
            if (isnothing(closing) == false)
                description = String(strip(rest[last(closing)+1:end]));
                break;
            end
        end
        if (isempty(description) == true)
            throw(ArgumentError("the docstring of $(type_name) does not describe the field $(field_name)"));
        end
        for sentence ∈ OPTIONAL_FIELD_SENTENCES
            description = replace(description, sentence => "");
        end
        description = replace(description, OPTIONAL_FIELD_START => OPTIONAL_ARGUMENT_START);
        description = _plain_text(description);
        if (kind == Dates.DateTime)
            description = description * TIME_FIELD_SENTENCE;
        end

        # a field that cannot be nothing is required, unless its description names a default -
        required = (field_type == kind && occursin(DEFAULT_FIELD_WORDS, description) == false);

        field = Dict{String,Any}();
        field["name"] = string(field_name);
        field["schema"] = _field_schema(kind);
        field["required"] = required;
        field["description"] = description;
        field["kind"] = kind; # the Julia type, which the server uses and does not send
        push!(fields, field);
    end

    entry = Dict{String,Any}();
    entry["name"] = type_name[length(ENDPOINT_NAME_PREFIX)+1:end-length(ENDPOINT_NAME_SUFFIX)];
    entry["area"] = _endpoint_area(model_type);
    entry["path"] = path;

    # GDELT limits the requests to the host of its query APIs. The SDK reads the files and the lookup tables from
    # the host of the files, which GDELT does not limit -
    entry["limited"] = (model_type <: GdeltSDK.AbstractGdeltQueryEndpointModel);

    entry["summary"] = summary;
    entry["fields"] = fields;
    entry["type"] = model_type; # the Julia type, which the server uses and does not send
    return entry;
end

# What the server tells a client about one endpoint: its entry without the Julia types -
function _endpoint_row(entry::AbstractDict)::Dict{String,Any}

    row = Dict{String,Any}();
    for key ∈ ["name", "area", "path", "limited", "summary"]
        row[key] = entry[key];
    end
    return row;
end

# Find the entry of an endpoint by its name, e.g., DocArticleList. The name of the model, e.g.,
# MyGdeltDocArticleListEndpointModel, works too -
function _find_endpoint(configuration::AbstractDict, name::String)::Dict{String,Any}

    endpoints = configuration["endpoints"];
    if (haskey(endpoints, name) == true)
        return endpoints[name];
    end
    if (startswith(name, ENDPOINT_NAME_PREFIX) == true && endswith(name, ENDPOINT_NAME_SUFFIX) == true)
        short = name[length(ENDPOINT_NAME_PREFIX)+1:end-length(ENDPOINT_NAME_SUFFIX)];
        if (haskey(endpoints, short) == true)
            return endpoints[short];
        end
    end
    throw(ArgumentError("there is no endpoint named $(name). Call list_endpoints for the names of the endpoints."));
end

# Turn one JSON value of a call into the Julia value that the build method of the SDK takes for a field. The
# text of a time becomes a DateTime. Every other value goes to the build method as it is, and the build method
# checks it -
function _field_value(value, kind::Type, name::String)

    if (kind == Dates.DateTime)
        if (isa(value, AbstractString) == false)
            throw(ArgumentError("the $(name) must be the text of a time, e.g., \"2026-12-01T00:00:00\""));
        end
        parsed = tryparse(Dates.DateTime, String(value));
        if (isnothing(parsed) == true)
            throw(ArgumentError("the $(name) must be a time, e.g., \"2026-12-01T00:00:00\" or \"2026-12-01\", " *
                "and the call gave \"$(value)\""));
        end
        return parsed;
    elseif (kind == String)
        if (isa(value, AbstractString) == true)
            return String(value);
        end
    elseif (kind == Int64)
        if (isa(value, Integer) == true && isa(value, Bool) == false)
            return Int64(value);
        end
    end
    return value;
end

# Build the endpoint model of a call from its JSON arguments. An argument that is not a field of the endpoint is
# an error that lists the fields. An argument whose value is null is left out. The build method of the SDK checks
# the values, and its error message goes back to the language model -
function _endpoint_model(entry::AbstractDict, arguments::AbstractDict)::GdeltSDK.AbstractGdeltEndpointModel

    # the kind of each field, by its name -
    kinds = Dict{String,Type}();
    field_names = Array{String,1}();
    for field ∈ entry["fields"]
        kinds[field["name"]] = field["kind"];
        push!(field_names, field["name"]);
    end

    # read each argument into the value that the build method takes -
    keys_given = Array{Symbol,1}();
    values_given = Array{Any,1}();
    for (name, value) ∈ arguments
        if (haskey(kinds, name) == false)
            if (isempty(field_names) == true)
                throw(ArgumentError("unknown argument: $(name). The endpoint $(entry["name"]) takes no arguments."));
            end
            throw(ArgumentError("unknown argument: $(name). The arguments of the endpoint $(entry["name"]) are: " *
                "$(join(field_names, ", "))."));
        end
        if (isnothing(value) == true)
            continue;
        end
        push!(keys_given, Symbol(name));
        push!(values_given, _field_value(value, kinds[name], name));
    end

    # the build method takes its data as a NamedTuple -
    data = NamedTuple{Tuple(keys_given)}(Tuple(values_given));
    return GdeltSDK.build(entry["type"], data);
end

# The properties of an input schema for the fields of an endpoint, and the names of the required fields -
function _endpoint_properties(entry::AbstractDict)

    properties = Dict{String,Any}();
    required = Array{String,1}();
    for field ∈ entry["fields"]
        property = copy(field["schema"]);
        property["description"] = field["description"];
        properties[field["name"]] = property;
        if (field["required"] == true)
            push!(required, field["name"]);
        end
    end
    return (properties, required);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    endpoint_registry() -> Dict{String,Dict{String,Any}}

Read the endpoints of the GDELT SDK: one entry for each endpoint model that the SDK exports, keyed by the name
of the endpoint, e.g., `"DocArticleList"` for `GdeltSDK.MyGdeltDocArticleListEndpointModel`.

### Returns
- `Dict{String,Dict{String,Any}}`: the entries. An entry holds the keys `"name"`, `"area"` (e.g., `"doc"` or
  `"file"`), `"path"`, `"limited"` (whether GDELT limits the requests to the endpoint), `"summary"`, `"fields"`
  (the name, the JSON Schema, the description, and whether it is required, for each field), and `"type"` (the
  endpoint model).

### Throws
- `ArgumentError`: when the docstring of an endpoint model does not name its path or does not describe one of its fields.
"""
function endpoint_registry()::Dict{String,Dict{String,Any}}

    registry = Dict{String,Dict{String,Any}}();
    for name ∈ names(GdeltSDK)

        # an endpoint model is a concrete subtype of AbstractGdeltEndpointModel -
        value = getfield(GdeltSDK, name);
        if (isa(value, Type) == false || isabstracttype(value) == true)
            continue;
        end
        if ((value <: GdeltSDK.AbstractGdeltEndpointModel) == false)
            continue;
        end
        entry = _endpoint_entry(value);
        registry[entry["name"]] = entry;
    end
    return registry;
end
# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
