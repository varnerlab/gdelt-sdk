# =============================================================================
# GdeltSDK | the handlers
# =============================================================================
# A handler turns the body of a GDELT response into a table. The api(...)
# method calls a handler as handler(model, body), where model is the type of
# the endpoint model and body is the response body: a String for a query API,
# a file list, or a lookup table, and the bytes Vector{UInt8} for a packed file.
#
# The `_default_handler` function has one method per endpoint type, so
# api(client, model) returns the right table with no handler argument. Pass
# handler = ... to api(...) to use another handler, e.g. one of your own that
# returns the parsed JSON.
#
# The query APIs answer {} or an empty list when nothing matches a query. A
# handler returns a table with no rows and its usual columns for such an
# answer, so that code which reads a column works whether or not there are rows.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the two forms of a time in the JSON of the query APIs: 20261212T013000Z in an
# article list and in a timeline, and 2024-09-05T16:28:06Z in a list of clips -
const _GDELT_JSON_TIME_FORMAT = dateformat"yyyymmddTHHMMSSZ";
const _GDELT_JSON_CLIP_TIME_FORMAT = dateformat"yyyy-mm-ddTHH:MM:SSZ";

# The columns of each table of the query APIs: the key of GDELT's JSON, which is
# also the name of the column, and the type of the column. A column of the type
# Any keeps the value as the JSON parser read it, e.g. a list.

# an article of the DOC 2.0 API -
const _GDELT_ARTICLE_COLUMNS = ["url" => String, "url_mobile" => String, "title" => String,
    "seendate" => DateTime, "socialimage" => String, "domain" => String, "language" => String,
    "sourcecountry" => String];

# a time step of a timeline, and the two timelines whose time steps hold more -
const _GDELT_TIMELINE_COLUMNS = ["series" => String, "date" => DateTime, "value" => Float64];
const _GDELT_TIMELINE_RAW_COLUMNS = vcat(_GDELT_TIMELINE_COLUMNS, ["norm" => Float64]);
const _GDELT_TIMELINE_INFO_COLUMNS = vcat(_GDELT_TIMELINE_COLUMNS, ["toparts" => Any]);

# a tone bin of a tone chart, and a word of a word cloud -
const _GDELT_TONECHART_COLUMNS = ["bin" => Int64, "count" => Int64, "toparts" => Any];
const _GDELT_WORDCLOUD_COLUMNS = ["label" => String, "count" => Float64];

# a sentence of the Context 2.0 API -
const _GDELT_CONTEXT_COLUMNS = ["url" => String, "title" => String, "seendate" => DateTime,
    "socialimage" => String, "domain" => String, "language" => String, "isquote" => Int64,
    "sentence" => String, "context" => String];

# a clip of the TV 2.0 API, and a second of airtime of the TV AI API -
const _GDELT_TV_CLIP_COLUMNS = ["preview_url" => String, "ia_show_id" => String, "date" => DateTime,
    "station" => String, "show" => String, "show_date" => DateTime, "preview_thumb" => String,
    "snippet" => String];
const _GDELT_TVAI_CLIP_COLUMNS = ["iaClipUrl" => String, "iaShowId" => String, "date" => DateTime,
    "station" => String, "show" => String, "dateShow" => DateTime, "iaThumbnailUrl" => String,
    "ocr" => String, "asr" => String, "caption" => String, "captionNlp" => String,
    "visualEntities" => String];

# a station of the TV 2.0 API, and a station of the TV AI API -
const _GDELT_TV_STATION_COLUMNS = ["StationID" => String, "Description" => String, "Market" => String,
    "Network" => String, "StartDate" => DateTime, "EndDate" => DateTime];
const _GDELT_TVAI_STATION_COLUMNS = ["StationID" => String, "Label" => String, "LabelLong" => String];

# a show of a show chart, and a station of a station chart -
const _GDELT_SHOW_CHART_COLUMNS = ["show" => String, "count" => Float64];
const _GDELT_STATION_CHART_COLUMNS = ["station" => String, "count" => Float64];

# an entity of the closed captions, and a label of the picture, of the TV AI API -
const _GDELT_CAPTION_ENTITY_COLUMNS = ["mid" => String, "label" => String];
const _GDELT_VISUAL_ENTITY_COLUMNS = ["label" => String];

# the four lists in the answer of the TrendingTopics mode, in the order of the answer -
const _GDELT_TRENDING_LISTS = ["OverallTrendingTopics", "StationTrendingTopics", "StationTopTopics",
    "OverallTrendingPhrases"];

# The columns of the GDELT 2.0 files that hold numbers. Every other column is
# text: a code such as EventCode keeps its leading zero, and a column of the
# GKG that holds a delimited list stays as GDELT wrote it.
const _GDELT_EVENT_NUMBERS = Dict{String,DataType}(
    "GLOBALEVENTID" => Int64, "SQLDATE" => Int64, "MonthYear" => Int64, "Year" => Int64,
    "FractionDate" => Float64, "IsRootEvent" => Int64, "QuadClass" => Int64,
    "GoldsteinScale" => Float64, "NumMentions" => Int64, "NumSources" => Int64,
    "NumArticles" => Int64, "AvgTone" => Float64,
    "Actor1Geo_Type" => Int64, "Actor1Geo_Lat" => Float64, "Actor1Geo_Long" => Float64,
    "Actor2Geo_Type" => Int64, "Actor2Geo_Lat" => Float64, "Actor2Geo_Long" => Float64,
    "ActionGeo_Type" => Int64, "ActionGeo_Lat" => Float64, "ActionGeo_Long" => Float64,
    "DATEADDED" => Int64);

const _GDELT_MENTION_NUMBERS = Dict{String,DataType}(
    "GLOBALEVENTID" => Int64, "EventTimeDate" => Int64, "MentionTimeDate" => Int64,
    "MentionType" => Int64, "SentenceID" => Int64, "Actor1CharOffset" => Int64,
    "Actor2CharOffset" => Int64, "ActionCharOffset" => Int64, "InRawText" => Int64,
    "Confidence" => Int64, "MentionDocLen" => Int64, "MentionDocTone" => Float64);

const _GDELT_GKG_NUMBERS = Dict{String,DataType}(
    "DATE" => Int64, "SourceCollectionIdentifier" => Int64);

# The columns of the GDELT 1.0 GKG files that hold numbers. The 1.0 events
# files hold numbers in the same columns as the 2.0 events files.
const _GDELT_V1_GKG_NUMBERS = Dict{String,DataType}("DATE" => Int64, "NUMARTS" => Int64);

const _GDELT_V1_GKG_COUNT_NUMBERS = Dict{String,DataType}(
    "DATE" => Int64, "NUMARTS" => Int64, "NUMBER" => Int64, "GEO_TYPE" => Int64,
    "GEO_LAT" => Float64, "GEO_LONG" => Float64);

# The columns of the tab-delimited files of the other datasets that hold
# numbers. The HOUR of an ngram file stays text, so that "0010" keeps its zeros.
const _GDELT_FRONTPAGE_GRAPH_NUMBERS = Dict{String,DataType}(
    "DATE" => Int64, "LinkID" => Int64, "LinkPercentMaxID" => Float64);
const _GDELT_NGRAM_NUMBERS = Dict{String,DataType}(
    "DATE" => Int64, "CHARLEN" => Int64, "COUNT" => Int64);
const _GDELT_VISUAL_GKG_NUMBERS = Dict{String,DataType}("DATE" => Int64);

# The columns of the lookup tables, which have no header row, and the columns
# among them that hold numbers. The GCAM codebook has a header row, and its
# columns are GDELT_GCAM_COLUMNS.
const _GDELT_THEME_LOOKUP_COLUMNS = ["theme", "count"];
const _GDELT_CODE_LOOKUP_COLUMNS = ["code", "name"];
const _GDELT_TAG_LOOKUP_COLUMNS = ["tag", "count"];
const _GDELT_LOOKUP_NUMBERS = Dict{String,DataType}("count" => Int64);
const _GDELT_GCAM_NUMBERS = Dict{String,DataType}("DictionaryID" => Int64, "DimensionID" => Int64);

"""
    _file_columns(model::Type) -> Vector{String}

The names of the columns of the tab-delimited file, or of the lookup table,
that the endpoint `model` returns. One handler serves every such endpoint, and
reads the columns of each endpoint from the methods of this function.

### Throws
- `ArgumentError`: when `model` is not an endpoint of a tab-delimited file of the other datasets, or of a lookup table.
"""
function _file_columns(model::Type)::Vector{String}

    throw(ArgumentError("$(model) is not the model of a tab-delimited file of the other datasets, " *
        "or of a lookup table, so this handler does not know the columns of its response."));
end

_file_columns(::Type{MyGdeltFrontpageGraphFileEndpointModel}) = GDELT_FRONTPAGE_GRAPH_COLUMNS;
_file_columns(::Type{MyGdeltWebNGramsFileEndpointModel}) = GDELT_WEB_NGRAM_COLUMNS;
_file_columns(::Type{MyGdeltWebCharGramsFileEndpointModel}) = GDELT_WEB_CHARGRAM_COLUMNS;
_file_columns(::Type{MyGdeltTelevisionNGramsFileEndpointModel}) = GDELT_TV_NGRAM_COLUMNS;
_file_columns(::Type{MyGdeltTelevisionNGrams2FileEndpointModel}) = GDELT_TV_NGRAM2_COLUMNS;
_file_columns(::Type{MyGdeltRadioNGramsFileEndpointModel}) = GDELT_RADIO_NGRAM_COLUMNS;
_file_columns(::Type{MyGdeltThemesLookupEndpointModel}) = _GDELT_THEME_LOOKUP_COLUMNS;
_file_columns(::Type{MyGdeltCountriesLookupEndpointModel}) = _GDELT_CODE_LOOKUP_COLUMNS;
_file_columns(::Type{MyGdeltLanguagesLookupEndpointModel}) = _GDELT_CODE_LOOKUP_COLUMNS;
_file_columns(::Type{MyGdeltImageTagsLookupEndpointModel}) = _GDELT_TAG_LOOKUP_COLUMNS;
_file_columns(::Type{MyGdeltImageWebTagsLookupEndpointModel}) = _GDELT_TAG_LOOKUP_COLUMNS;
_file_columns(::Type{MyGdeltGcamCodebookLookupEndpointModel}) = GDELT_GCAM_COLUMNS;

"""
    _file_numbers(model::Type) -> Dict{String,DataType}

The columns that hold numbers in the tab-delimited file, or in the lookup
table, that the endpoint `model` returns: the name of each column, and `Int64`
or `Float64`. An endpoint with no method of its own has the columns of an
ngram file.
"""
function _file_numbers(model::Type)::Dict{String,DataType}

    return _GDELT_NGRAM_NUMBERS;
end

_file_numbers(::Type{MyGdeltFrontpageGraphFileEndpointModel}) = _GDELT_FRONTPAGE_GRAPH_NUMBERS;
_file_numbers(::Type{T}) where T <: AbstractGdeltLookupEndpointModel = _GDELT_LOOKUP_NUMBERS;
_file_numbers(::Type{MyGdeltGcamCodebookLookupEndpointModel}) = _GDELT_GCAM_NUMBERS;

"""
    _ordered_json_body(body::String) -> OrderedDict{String,Any}

Parse the JSON object that a query API returned, with the keys of each object
in the order in which GDELT wrote them. The handlers that make one column per
key of GDELT's answer use this function, so that the columns are in the order
of the answer. A blank body gives an empty dictionary.

### Throws
- `GdeltError`: when `body` is not a JSON object. The error holds the text of `body`, which is how GDELT reports some errors.
"""
function _ordered_json_body(body::String)::OrderedDict{String,Any}

    if (isempty(strip(body)) == true)
        return OrderedDict{String,Any}();
    end

    payload = _json_object(body);
    if (isnothing(payload) == true)
        throw(GdeltError(200, "", first(strip(body), _MESSAGE_LENGTH)));
    end

    return payload;
end

"""
    _text_column(values::Vector{Any}) -> Vector{String}

The values of one column as text: `""` for a value that is `missing`, and the
text of every other value.
"""
function _text_column(values::Vector{Any})::Vector{String}

    column = String[];
    for value ∈ values
        if (ismissing(value) == true)
            push!(column, "");
        else
            push!(column, string(value));
        end
    end

    return column;
end

"""
    _json_datetime(text::AbstractString) -> Union{Nothing,DateTime}

The date and time written in `text`, or `nothing` when `text` is in neither of
the two forms that the query APIs write: `20261212T013000Z` and
`2024-09-05T16:28:06Z`.
"""
function _json_datetime(text::AbstractString)::Union{Nothing,DateTime}

    if (occursin(r"^[0-9]{8}T[0-9]{6}Z\z", text) == true)
        return tryparse(DateTime, text, _GDELT_JSON_TIME_FORMAT);
    end
    if (occursin(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z\z", text) == true)
        return tryparse(DateTime, text, _GDELT_JSON_CLIP_TIME_FORMAT);
    end

    return nothing;
end

"""
    _decimal_int64(text::AbstractString) -> Union{Nothing,Int64}

Read an exact signed 64-bit integer from decimal or scientific notation.
An integer can have at most 19 significant decimal digits. Count the decimal
places before appending zeros so even a large exponent needs no large power of ten.
"""
function _decimal_int64(text::AbstractString)::Union{Nothing,Int64}

    integer = tryparse(Int64, text);
    if (isnothing(integer) == false)
        return integer;
    end

    parts = match(r"^([+-]?)([0-9]*)(?:\.([0-9]*))?(?:[eE]([+-]?[0-9]+))?\z", strip(text));
    if (isnothing(parts) == true)
        return nothing;
    end
    sign, whole, fraction, exponent_text = parts.captures;
    fraction = something(fraction, "");
    digits = whole * fraction;
    if (isempty(digits) == true)
        return nothing;
    end
    digits = lstrip(digits, '0');
    if (isempty(digits) == true)
        return Int64(0);
    end

    significant = rstrip(digits, '0');
    trailing_zeros = length(digits) - length(significant);
    minimum_exponent = length(fraction) - trailing_zeros;
    exponent = tryparse(Int, something(exponent_text, "0"));
    if (isnothing(exponent) == true || length(significant) > 19)
        return nothing;
    end
    if (minimum_exponent <= exponent <= minimum_exponent + (19 - length(significant)))
        return tryparse(Int64, sign * significant * repeat("0", exponent - minimum_exponent));
    end

    return nothing;
end

"""
    _typed_field(entry::AbstractDict, key::String, kind::Type)

The value that `entry` holds under `key`, as a `kind`, where `kind` is the type
of a column: `String`, `Int64`, `Float64`, `DateTime`, or `Any`.

A `String` column takes `""` for a key that `entry` does not have, because
GDELT leaves out some text fields, e.g. the image of an article. An absent number becomes
`missing`. A number can be a JSON number or numeric text.

### Throws
- `GdeltError`: when a time is absent or a present value cannot be read as the requested type.
"""
function _typed_field(entry::AbstractDict, key::String, kind::Type)

    value = get(entry, key, nothing);

    # the value as the JSON parser read it -
    if (kind === Any)
        return value;
    end

    if (kind === String)
        if (isnothing(value) == true)
            return "";
        end
        return string(value);
    end

    if (kind === DateTime && isa(value, AbstractString) == true)
        time = _json_datetime(value);
        if (isnothing(time) == false)
            return time;
        end
    end

    if (kind === Int64 || kind === Float64)
        if (isnothing(value) == true)
            return missing;
        end
        number = value;
        if (isa(value, AbstractString) == true)
            if (kind === Int64)
                number = _decimal_int64(value);
            else
                number = tryparse(Int64, value);
                if (isnothing(number) == true)
                    number = tryparse(Float64, value);
                end
            end
        end
        if (isa(number, Real) == true && isa(number, Bool) == false && isfinite(number) == true)
            if (kind === Int64 && isinteger(number) == true && typemin(Int64) <= number <= typemax(Int64))
                return Int64(number);
            end
            if (kind === Float64 && Float64(number) == number)
                return Float64(number);
            end
        end
    end

    throw(GdeltError(200, "", "GDELT's answer holds an entry whose $(key) is $(repr(value)), " *
        "which is not a $(kind). GDELT may have changed the form of this answer."));
end

"""
    _entries_table(entries::AbstractVector, columns::Vector{<:Pair}) -> DataFrame

A table with one row per entry of `entries`, where an entry is one JSON object
of a GDELT answer. Each of `columns` is the key of an entry, which becomes the
name of a column, and the type of that column. No entries give a table with no
rows and the same columns. Additional keys in populated answers retain their
values as separate columns, with `missing` for a key absent from a row.

### Throws
- `GdeltError`: when an entry is not a JSON object, or holds a value that is not of the type of its column.
"""
function _entries_table(entries::AbstractVector, columns::Vector{<:Pair})::DataFrame

    # the empty columns, each of its type -
    table = DataFrame();
    for (name, kind) ∈ columns
        table[!, name] = kind[];
    end

    # retain additional fields alongside the known columns -
    known = Set(names(table));
    extra_keys = String[];
    extra_values = Dict{String,Vector{Any}}();
    for (index, entry) ∈ enumerate(entries)

        if (isa(entry, AbstractDict) == false)
            throw(GdeltError(200, "", "GDELT's answer holds the entry $(repr(entry)), which is " *
                "not a JSON object. GDELT may have changed the form of this answer."));
        end

        row = Any[];
        for (name, kind) ∈ columns
            push!(row, _typed_field(entry, name, kind));
        end
        push!(table, row; promote = true);

        extras = OrderedDict{String,Any}();
        for (key, value) ∈ entry
            if (in(key, known) == false)
                extras[key] = value;
            end
        end
        _add_record!(extra_keys, extra_values, extras, index);
    end
    for key ∈ extra_keys
        table[!, key] = _narrowed_column(extra_values[key]);
    end

    return table;
end

"""
    _json_list(payload::AbstractDict, key::String) -> Vector

Read the named list in a query response. GDELT also sends an empty object
when nothing matches a query.

### Throws
- `GdeltError`: when a nonempty object lacks `key` or the value under `key` is not a list.
"""
function _json_list(payload::AbstractDict, key::String)::Vector

    if (isempty(payload) == true)
        return Any[];
    end
    if (haskey(payload, key) == false)
        detail = get(payload, "error", "expected a list under $(key), found keys $(collect(keys(payload)))");
        throw(GdeltError(200, "", first(string(detail), _MESSAGE_LENGTH)));
    end
    entries = payload[key];
    if (isa(entries, Vector) == false)
        throw(GdeltError(200, "", "GDELT's answer holds $(repr(entries)) under $(key), which is " *
            "not a list. GDELT may have changed the form of this answer."));
    end

    return entries;
end

"""
    _timeline_table(body::String, model::Type, columns::Vector{<:Pair}) -> DataFrame

The table of a timeline answer, `{"query_details": {...}, "timeline": [{"series": ..., "data": [...]}]}`,
with one row per series and time step. The `columns` are `series`, then the
keys of a time step. Each text value of `query_details`, e.g. `title` and
`date_resolution`, is stored in the metadata of the table under its key.
"""
function _timeline_table(body::String, model::Type, columns::Vector{<:Pair})::DataFrame

    payload = _ordered_json_body(body);

    # put the name of its series into each time step, so a time step is a row -
    steps = OrderedDict{String,Any}[];
    for series ∈ _json_list(payload, "timeline")
        if (isa(series, AbstractDict) == false)
            throw(GdeltError(200, "", "a timeline series must be a JSON object"));
        end
        for step ∈ _json_list(series, "data")
            if (isa(step, AbstractDict) == false)
                throw(GdeltError(200, "", "a timeline step must be a JSON object"));
            end
            row = OrderedDict{String,Any}(step);
            row["series"] = get(series, "series", "");
            push!(steps, row);
        end
    end
    table = _entries_table(steps, columns);

    # what GDELT says about the query: its title and its time step -
    return _note_query_details!(table, payload);
end

"""
    _list_key(model::Type) -> String

The key under which GDELT's answer holds the list of entries of the endpoint
`model`, e.g. `"clips"`. The answer of several endpoints is one list of entries
of one form: clips, stations, the shows or the stations of a chart, entities,
and the sentences of the Context 2.0 API. The `_list_table` function makes the
table of each such endpoint, and reads the key and the columns of the endpoint
from the methods of `_list_key` and `_list_columns`.

### Throws
- `ArgumentError`: when the answer of `model` is not one list of entries.
"""
function _list_key(model::Type)::String

    throw(ArgumentError("$(model) is not the model of an endpoint whose answer is one list of " *
        "entries, so this handler does not know which list of the response to read."));
end

_list_key(::Type{MyGdeltContextArticleListEndpointModel}) = "articles";
_list_key(::Type{MyGdeltTelevisionClipGalleryEndpointModel}) = "clips";
_list_key(::Type{MyGdeltTelevisionShowChartEndpointModel}) = "showchart";
_list_key(::Type{MyGdeltTelevisionStationChartEndpointModel}) = "stationchart";
_list_key(::Type{MyGdeltTelevisionStationDetailsEndpointModel}) = "station_details";
_list_key(::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}) = "capnlpentity_details";
_list_key(::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}) = "clips";
_list_key(::Type{MyGdeltTelevisionAIShowChartEndpointModel}) = "showchart";
_list_key(::Type{MyGdeltTelevisionAIStationChartEndpointModel}) = "stationchart";
_list_key(::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}) = "station_details";
_list_key(::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}) = "visualentity_details";

"""
    _list_columns(model::Type) -> Vector{<:Pair}

The columns of the table of the endpoint `model`: each key of an entry of the
list that [`_list_key`](@ref) names, and the type of its column.

### Throws
- `ArgumentError`: when the answer of `model` is not one list of entries.
"""
function _list_columns(model::Type)::Vector{<:Pair}

    throw(ArgumentError("$(model) is not the model of an endpoint whose answer is one list of " *
        "entries, so this handler does not know the columns of its response."));
end

_list_columns(::Type{MyGdeltContextArticleListEndpointModel}) = _GDELT_CONTEXT_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionClipGalleryEndpointModel}) = _GDELT_TV_CLIP_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionShowChartEndpointModel}) = _GDELT_SHOW_CHART_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionStationChartEndpointModel}) = _GDELT_STATION_CHART_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionStationDetailsEndpointModel}) = _GDELT_TV_STATION_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}) = _GDELT_CAPTION_ENTITY_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}) = _GDELT_TVAI_CLIP_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAIShowChartEndpointModel}) = _GDELT_SHOW_CHART_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAIStationChartEndpointModel}) = _GDELT_STATION_CHART_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}) = _GDELT_TVAI_STATION_COLUMNS;
_list_columns(::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}) = _GDELT_VISUAL_ENTITY_COLUMNS;

"""
    _note_query_details!(table::DataFrame, payload::AbstractDict) -> DataFrame

Store what GDELT says about the query in the metadata of `table`: each text
value that the answer `payload` holds under `query_details`, e.g. `title` and
`date_resolution`, under its key. An answer with no `query_details` adds no
metadata.
"""
function _note_query_details!(table::DataFrame, payload::AbstractDict)::DataFrame

    details = get(payload, "query_details", nothing);
    if (isa(details, AbstractDict) == false)
        return table;
    end

    for (key, value) ∈ details
        if (isa(value, AbstractString) == true)
            metadata!(table, key, String(value); style = :note);
        end
    end

    return table;
end

"""
    _list_table(model::Type, body::String) -> DataFrame

The table of an endpoint whose answer is one list of entries, with one row per
entry, and with what GDELT says about the query in the metadata of the table.
The [`_list_key`](@ref) and [`_list_columns`](@ref) functions give the key of
the list and the columns of the table for `model`.

### Throws
- `ArgumentError`: when the answer of `model` is not one list of entries.
- `GdeltError`: when `body` is not a JSON object, or an entry does not have the form of its columns.
"""
function _list_table(model::Type, body::String)::DataFrame

    # which list to read, and under which columns -
    key = _list_key(model);
    columns = _list_columns(model);

    payload = _ordered_json_body(body);
    table = _entries_table(_json_list(payload, key), columns);

    return _note_query_details!(table, payload);
end

"""
    _feature_point(feature) -> Tuple{Float64,Float64}

The longitude and the latitude of a GeoJSON feature, which GeoJSON writes as
`"geometry": {"coordinates": [longitude, latitude]}`.

### Throws
- `GdeltError`: when `feature` is not a JSON object, or has no pair of numbers under `geometry` and `coordinates`.
"""
function _feature_point(feature)::Tuple{Float64,Float64}

    coordinates = nothing;
    if (isa(feature, AbstractDict) == true)
        geometry = get(feature, "geometry", nothing);
        if (isa(geometry, AbstractDict) == true)
            coordinates = get(geometry, "coordinates", nothing);
        end
    end

    if (isa(coordinates, Vector) == true && length(coordinates) >= 2 &&
        isa(coordinates[1], Real) == true && isa(coordinates[2], Real) == true &&
        isa(coordinates[1], Bool) == false && isa(coordinates[2], Bool) == false)
        return (Float64(coordinates[1]), Float64(coordinates[2]));
    end

    throw(GdeltError(200, "", "GDELT's answer holds the feature $(first(repr(feature), _MESSAGE_LENGTH)), " *
        "which has no pair of coordinates. GDELT may have changed the form of this answer."));
end

"""
    _datetime_column(values::AbstractVector, name::String) -> Vector

The values of the column `name` as times in UTC, where each value is text in a
form that [`_json_datetime`](@ref) reads. An absent time stays `missing`.

### Throws
- `GdeltError`: when a present value cannot be read as a time.
"""
function _datetime_column(values::AbstractVector, name::String)::Vector

    times = DateTime[];
    if (any(ismissing, values) == true)
        times = Union{Missing,DateTime}[];
    end
    for value ∈ values
        if (ismissing(value) == true)
            push!(times, missing);
            continue;
        end

        time = nothing;
        if (isa(value, AbstractString) == true)
            time = _json_datetime(value);
        end
        if (isnothing(time) == true)
            throw(GdeltError(200, "", "GDELT's answer holds a record whose $(name) is $(repr(value)), " *
                "which is not a time. GDELT may have changed the form of this answer."));
        end

        push!(times, time);
    end

    return times;
end

"""
    _default_handler(model::Type{T}, body) where T <: AbstractGdeltEndpointModel

The handler that [`api`](@ref) uses for an endpoint model of type `model` when
the caller passes no handler. Each endpoint type has its own method.
"""
function _default_handler end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    process_articles_response_dataframe(model::Type, body::String) -> DataFrame

Turn a list of articles from the DOC 2.0 API into a table with one row per article.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the key `articles`.

### Returns
- `DataFrame`: one row per article, with the columns:
    - `url::String`: the address of the article.
    - `url_mobile::String`: the address of the mobile version of the article, or `""`.
    - `title::String`: the title of the article.
    - `seendate::DateTime`: when GDELT saw the article, in UTC.
    - `socialimage::String`: the address of the image that the article names for social media, or `""`.
    - `domain::String`: the domain of the outlet, e.g. `"reuters.com"`.
    - `language::String`: the language of the article, e.g. `"English"`.
    - `sourcecountry::String`: the country of the outlet, e.g. `"United States"`.

  The table has no rows when no article matches the query.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_articles_response_dataframe(model::Type, body::String)::DataFrame

    payload = _ordered_json_body(body);

    return _entries_table(_json_list(payload, "articles"), _GDELT_ARTICLE_COLUMNS);
end

"""
    process_images_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of an image mode of the DOC 2.0 API, `ImageCollage`,
`ImageCollageInfo`, or `ImageCollageShare`, into a table with one row per image.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the key `imagecollage`.

### Returns
- `DataFrame`: one row per image, with the columns:
    - `imageurl::String`: the address of the image, or `""`.
    - `sourcearticleurl::String`: the address of the article that holds the image, or `""`.
    - one column for each other key that GDELT gives an image, under the name of the key, in the order of GDELT's answer. A column of text is a `String` column, a column of numbers is an `Int64` or a `Float64` column, and a column of lists keeps each list as the JSON parser read it. An image that lacks a key has `missing` in the column of the key.

  An image of the `ImageCollageShare` mode has the two keys `imageurl` and
  `sourcearticleurl`. The table has no rows, and those two columns, when the
  answer holds no image.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_images_response_dataframe(model::Type, body::String)::DataFrame

    payload = _ordered_json_body(body);

    # one row per image. The two keys of every table come first -
    keys_seen = ["imageurl", "sourcearticleurl"];    # the columns, in the order first seen
    values = Dict{String,Vector{Any}}(               # the values of each column, one per row
        "imageurl" => Any[], "sourcearticleurl" => Any[]);
    rows = 0;
    for image ∈ _json_list(payload, "imagecollage")

        if (isa(image, AbstractDict) == false)
            throw(GdeltError(200, "", "GDELT's answer holds the entry $(repr(image)), which is " *
                "not a JSON object. GDELT may have changed the form of this answer."));
        end

        rows += 1;
        _add_record!(keys_seen, values, image, rows);
    end

    table = DataFrame();
    for key ∈ keys_seen
        if (key == "imageurl" || key == "sourcearticleurl")
            table[!, key] = _text_column(values[key]);
        else
            table[!, key] = _narrowed_column(values[key]);
        end
    end

    return table;
end

"""
    process_timeline_response_dataframe(model::Type, body::String) -> DataFrame

Turn a timeline of a query API into a table with one row per series and time step.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the keys `query_details` and `timeline`.

### Returns
- `DataFrame`: one row per series and time step, with the columns:
    - `series::String`: the name of the series, e.g. `"Volume Intensity"`, a language, a country, or a television station.
    - `date::DateTime`: the start of the time step in UTC, or in the time zone requested with `timezoneadj` for television.
    - `value`: the series value as a `Float64`, or `missing` when GDELT omits the value. Depending on the mode, the value measures a percentage of coverage, an article count, average tone, a count of 15-second clips, or seconds of airtime.

  Additional fields in a time step become columns.

  The metadata of the table holds what GDELT says about the query: read the
  title with `metadata(table, "title")` and the length of a time step with
  `metadata(table, "date_resolution")`. The table has no rows, and no metadata,
  when nothing matches the query.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_timeline_response_dataframe(model::Type, body::String)::DataFrame

    return _timeline_table(body, model, _GDELT_TIMELINE_COLUMNS);
end

"""
    process_timeline_raw_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `TimelineVolRaw` mode of the DOC 2.0 API into a table
with one row per series and time step.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the keys `query_details` and `timeline`.

### Returns
- `DataFrame`: the columns `series`, `date`, and `value` of [`process_timeline_response_dataframe`](@ref), where `value` is the number of articles that match the query in the time step, and the column:
    - `norm`: the total number of articles GDELT monitored in the time step as a `Float64`, or `missing` when GDELT omits the count.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_timeline_raw_response_dataframe(model::Type, body::String)::DataFrame

    return _timeline_table(body, model, _GDELT_TIMELINE_RAW_COLUMNS);
end

"""
    process_timeline_info_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `TimelineVolInfo` mode of the DOC 2.0 API into a table
with one row per series and time step.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the keys `query_details` and `timeline`.

### Returns
- `DataFrame`: the columns `series`, `date`, and `value` of [`process_timeline_response_dataframe`](@ref), and the column:
    - `toparts::Any`: the list of the most relevant articles of the time step, as GDELT's JSON gives the list. Each article is a dictionary.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_timeline_info_response_dataframe(model::Type, body::String)::DataFrame

    return _timeline_table(body, model, _GDELT_TIMELINE_INFO_COLUMNS);
end

"""
    process_tonechart_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `ToneChart` mode of the DOC 2.0 API into a table with
one row per tone bin.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the key `tonechart`.

### Returns
- `DataFrame`: one row per tone bin, with the columns:
    - `bin::Int64`: the tone of the bin, from very negative (below `0`) to very positive (above `0`).
    - `count::Int64`: the number of matching articles whose tone is in the bin.
    - `toparts::Any`: the list of the top articles of the bin. Each article is a dictionary with the keys `url` and `title`.

  The table has no rows when no article matches the query.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_tonechart_response_dataframe(model::Type, body::String)::DataFrame

    payload = _ordered_json_body(body);

    return _entries_table(_json_list(payload, "tonechart"), _GDELT_TONECHART_COLUMNS);
end

"""
    process_wordcloud_response_dataframe(model::Type, body::String) -> DataFrame

Turn a word cloud of a query API into a table with one row per word.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the key `wordcloud`.

### Returns
- `DataFrame`: one row per word or tag, with the columns:
    - `label::String`: the word or the tag.
    - `count::Float64`: the weight of the word, where the most frequent word has the weight `100.0`.

  The table has no rows when nothing matches the query.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_wordcloud_response_dataframe(model::Type, body::String)::DataFrame

    payload = _ordered_json_body(body);
    table = _entries_table(_json_list(payload, "wordcloud"), _GDELT_WORDCLOUD_COLUMNS);

    return _note_query_details!(table, payload);
end

"""
    process_context_articles_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the Context 2.0 API into a table with one row per sentence
that matches the query.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, [`MyGdeltContextArticleListEndpointModel`](@ref).
- `body::String`: the response body, a JSON object with the key `articles`.

### Returns
- `DataFrame`: one row per matching sentence, with the columns:
    - `url::String`: the address of the article that holds the sentence.
    - `title::String`: the title of the article.
    - `seendate::DateTime`: when GDELT saw the article, in UTC.
    - `socialimage::String`: the address of the image that the article names for social media, or `""`.
    - `domain::String`: the domain of the outlet, e.g. `"reuters.com"`.
    - `language::String`: the language of the article, e.g. `"ENGLISH"`.
    - `isquote::Int64`: the value `1` when the sentence holds a quotation mark, and `0` otherwise.
    - `sentence::String`: the sentence that matches the query.
    - `context::String`: the sentence with the text around it.

  The table has no rows when no sentence matches the query.

### Throws
- `ArgumentError`: when `model` is not the model of the Context 2.0 API.
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_context_articles_response_dataframe(model::Type, body::String)::DataFrame

    return _list_table(model, body);
end

"""
    process_clips_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `ClipGallery` mode of the TV 2.0 API or of the TV AI API
into a table with one row per clip.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, [`MyGdeltTelevisionClipGalleryEndpointModel`](@ref) or [`MyGdeltTelevisionAIClipGalleryEndpointModel`](@ref). The two APIs name the keys of a clip differently, so the model decides the columns.
- `body::String`: the response body, a JSON object with the key `clips`.

### Returns
- `DataFrame`: for the TV 2.0 API, one row per clip of 15 seconds, with the columns:
    - `preview_url::String`: the address of the clip at the Internet Archive.
    - `ia_show_id::String`: the Internet Archive's identifier of the broadcast, e.g. `"CNNW_20240905_160000_Inside_Politics_With_Dana_Bash"`.
    - `date::DateTime`: when the clip aired.
    - `station::String`: the station, e.g. `"CNN"`.
    - `show::String`: the name of the show.
    - `show_date::DateTime`: when the show started.
    - `preview_thumb::String`: the address of a small picture of the clip.
    - `snippet::String`: the closed captions of the clip.

  For the TV AI API, one row per second of airtime, with the columns:
    - `iaClipUrl::String`: the address of the second at the Internet Archive.
    - `iaShowId::String`: the Internet Archive's identifier of the broadcast.
    - `date::DateTime`: when the second aired.
    - `station::String`: the station, e.g. `"cnn"`.
    - `show::String`: the name of the show.
    - `dateShow::DateTime`: when the show started.
    - `iaThumbnailUrl::String`: the address of a picture of the second.
    - `ocr::String`: the text on the screen.
    - `asr::String`: the machine transcript.
    - `caption::String`: the closed captions.
    - `captionNlp::String`: the entities of the closed captions.
    - `visualEntities::String`: the labels of the picture, separated by commas.

  The times are in UTC, or in the time zone of the `timezoneadj` field of the
  request. The metadata of the table holds the query as GDELT read it: read it
  with `metadata(table, "title")`. The table has no rows, and no metadata, when
  nothing matches the query.

### Throws
- `ArgumentError`: when `model` is not one of the two `ClipGallery` models.
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_clips_response_dataframe(model::Type, body::String)::DataFrame

    if (model !== MyGdeltTelevisionClipGalleryEndpointModel && model !== MyGdeltTelevisionAIClipGalleryEndpointModel)
        throw(ArgumentError("a clip response requires a television ClipGallery model, got $(model)"));
    end

    return _list_table(model, body);
end

"""
    process_stations_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `StationDetails` mode of the TV 2.0 API or of the TV AI
API into a table with one row per television station.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, [`MyGdeltTelevisionStationDetailsEndpointModel`](@ref) or [`MyGdeltTelevisionAIStationDetailsEndpointModel`](@ref). The two APIs describe a station differently, so the model decides the columns.
- `body::String`: the response body, a JSON object with the key `station_details`.

### Returns
- `DataFrame`: for the TV 2.0 API, one row per station, with the columns:
    - `StationID::String`: the identifier of the station, e.g. `"CNN"`. Write it after the `station:` operator of a query.
    - `Description::String`: the name of the station.
    - `Market::String`: the market of the station, e.g. `"National"`.
    - `Network::String`: the network of the station.
    - `StartDate::DateTime`: the start of the first broadcast of the station in the archive, in UTC.
    - `EndDate::DateTime`: the end of the last broadcast of the station in the archive, in UTC.

  For the TV AI API, one row per station, with the columns:
    - `StationID::String`: the identifier of the station, e.g. `"KGO"`. Write it after the `station:` operator of a query.
    - `Label::String`: the name of the station, e.g. `"ABC"`.
    - `LabelLong::String`: the name, the identifier, and the dates of the station as one text.

### Throws
- `ArgumentError`: when `model` is not one of the two `StationDetails` models.
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_stations_response_dataframe(model::Type, body::String)::DataFrame

    return _list_table(model, body);
end

"""
    process_chart_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `ShowChart` or the `StationChart` mode of the TV 2.0 API
or of the TV AI API into a table with one row per show or per station.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, one of the two `ShowChart` models or of the two `StationChart` models. The model decides which chart the handler reads.
- `body::String`: the response body, a JSON object with the keys `query_details` and `showchart` or `stationchart`.

### Returns
- `DataFrame`: one row per show, or one row per station, with the columns:
    - `show::String` or `station::String`: the name of the show, or the identifier of the station.
    - `count::Float64`: the value of the show or the station. For a show, the value is the percent of the matching airtime that the show aired. For a station of the TV 2.0 API, the value is the percent of the airtime of the station that matches the query, or a number of clips for a request with `datanorm = "raw"`. For a station of the TV AI API, the value is a number of seconds.

  The metadata of the table holds what GDELT says about the query: read the
  title with `metadata(table, "title")`, the search window with
  `metadata(table, "time")`, and the length of a time step with
  `metadata(table, "date_resolution")`. The table has no rows, and no metadata,
  when nothing matches the query.

### Throws
- `ArgumentError`: when `model` is not a `ShowChart` or a `StationChart` model.
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_chart_response_dataframe(model::Type, body::String)::DataFrame

    return _list_table(model, body);
end

"""
    process_entities_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `CapNlpEntityDetails` or the `VisualEntityDetails` mode
of the TV AI API into a table with one row per entity or per label.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, [`MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel`](@ref) or [`MyGdeltTelevisionAIVisualEntityDetailsEndpointModel`](@ref). The model decides which list the handler reads.
- `body::String`: the response body, a JSON object with the key `capnlpentity_details` or `visualentity_details`.

### Returns
- `DataFrame`: for the `CapNlpEntityDetails` mode, one row per entity of the closed captions, most frequent entity first, with the columns:
    - `mid::String`: the identifier of the entity, e.g. `"/m/09c7w0"`. Write it after the `capnlp:` operator of a query.
    - `label::String`: the name of the entity, e.g. `"U.S."`.

  For the `VisualEntityDetails` mode, one row per label of the picture, most
  frequent label first, with the column:
    - `label::String`: the label, e.g. `"person"`. Write it after the `visual:` operator of a query.

### Throws
- `ArgumentError`: when `model` is not one of the two models.
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_entities_response_dataframe(model::Type, body::String)::DataFrame

    return _list_table(model, body);
end

"""
    process_trending_topics_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `TrendingTopics` mode of the TV 2.0 API into a table
with one row per topic.

GDELT's answer holds four lists: `OverallTrendingTopics` and
`OverallTrendingPhrases` for all the stations together, and
`StationTrendingTopics` and `StationTopTopics` with the topics of each
station. On 2026-12-12 each of the four lists was empty, so the handler keeps a
topic as the JSON parser reads it.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the four lists.

### Returns
- `DataFrame`: one row per topic, with the columns:
    - `list::String`: the name of the list that holds the topic, e.g. `"OverallTrendingTopics"`.
    - `station::Union{Missing,String}`: the station of the topic, or `missing` for a topic of one of the two overall lists.
    - `topic::Any`: the topic or the phrase, as GDELT's JSON gives it.

  The metadata of the table holds the time at which GDELT made the lists, as
  GDELT wrote it: read it with `metadata(table, "DateGenerated")`.

### Throws
- `GdeltError`: when `body` is not a JSON object, or one of the four lists is not a list.
"""
function process_trending_topics_response_dataframe(model::Type, body::String)::DataFrame

    payload = _ordered_json_body(body);

    table = DataFrame("list" => String[], "station" => Union{Missing,String}[], "topic" => Any[]);
    for list ∈ _GDELT_TRENDING_LISTS
        for entry ∈ _json_list(payload, list)

            # an entry of an overall list is a topic -
            if (startswith(list, "Overall") == true)
                push!(table, (list, missing, entry));
                continue;
            end

            # an entry of a station list holds the station and the topics of the station -
            if (isa(entry, AbstractDict) == false)
                throw(GdeltError(200, "", "GDELT's answer holds the entry $(repr(entry)) under $(list), which " *
                    "is not a JSON object. GDELT may have changed the form of this answer."));
            end
            station = string(get(entry, "Station", ""));
            for topic ∈ _json_list(entry, "Topics")
                push!(table, (list, station, topic));
            end
        end
    end

    # the time at which GDELT made the lists. The key of GDELT's answer ends with a colon -
    generated = get(payload, "DateGenerated:", nothing);
    if (isa(generated, AbstractString) == true)
        metadata!(table, "DateGenerated", String(generated); style = :note);
    end

    return table;
end

"""
    process_geojson_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the GKG GeoJSON 1.0 API into a table with one row per
record, where a record is a GeoJSON feature: one location, with its
coordinates and its properties.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a GeoJSON object with the key `features`.

### Returns
- `DataFrame`: one row per record, with the columns:
    - `longitude::Float64`: the longitude of the location, in degrees.
    - `latitude::Float64`: the latitude of the location, in degrees.
    - `urlpubtimedate`: when GDELT saw the article, as a UTC `DateTime` rounded to 15 minutes, or `missing` when the feature omits this property.
    - one column for each other property of the records, under the name that GDELT gives the property, in the order of GDELT's answer. The `outputfields` and the `outputtype` of the request decide the properties, e.g. `name` and `url`. A column of text is a `String` column and a column of numbers is an `Int64` or a `Float64` column. A record that lacks a property has `missing` in the column of the property.

  An answer with no records has the columns `longitude`, `latitude`, and `urlpubtimedate`.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors, when a record has no coordinates, or when a `urlpubtimedate` is not a time.
"""
function process_geojson_response_dataframe(model::Type, body::String)::DataFrame

    # the answer, with the properties of each record in the order GDELT wrote them -
    payload = _ordered_json_body(body);

    # one row per record: the coordinates, then the properties -
    keys_seen = ["longitude", "latitude", "urlpubtimedate"];
    values = Dict{String,Vector{Any}}("longitude" => Any[], "latitude" => Any[], "urlpubtimedate" => Any[]);
    rows = 0;
    for feature ∈ _json_list(payload, "features")

        longitude, latitude = _feature_point(feature);
        record = OrderedDict{String,Any}("longitude" => longitude, "latitude" => latitude);

        properties = get(feature, "properties", nothing);
        if (isa(properties, AbstractDict) == true)
            for (key, value) ∈ properties
                record[key] = value;
            end
        end

        rows += 1;
        _add_record!(keys_seen, values, record, rows);
    end

    # coordinates and publication time keep their types on an empty answer -
    if (rows == 0)
        return DataFrame("longitude" => Float64[], "latitude" => Float64[], "urlpubtimedate" => DateTime[]);
    end

    table = DataFrame();
    for key ∈ keys_seen
        table[!, key] = _narrowed_column(values[key]);
    end

    # the time of each record, which GDELT writes as text -
    table[!, "urlpubtimedate"] = _datetime_column(table[!, "urlpubtimedate"], "urlpubtimedate");

    return table;
end

"""
    process_file_list_response_dataframe(model::Type, body::String) -> DataFrame

Turn a GDELT file list into a table with one row per file.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body: one line per file, either `<size> <md5> <address>` or the address alone.

### Returns
- `DataFrame`: one row per file, with the columns:
    - `time::DateTime`: the time that starts the name of the file, in UTC. For a GDELT 2.0 file the time is the stamp of its batch.
    - `url::String`: the address of the file, as GDELT wrote it.
    - `name::String`: the name of the file, e.g. `"20261212141500.gkg.csv.zip"`.
    - `size::Union{Missing,Int64}`: the size of the file in bytes, or `missing` when the list does not give sizes.
    - `md5::Union{Missing,String}`: the MD5 hash of the file, or `missing` when the list does not give hashes.

  Individual lines that do not name a file are skipped.

### Throws
- `GdeltError`: when a nonblank inventory contains no recognizable file entries.
"""
function process_file_list_response_dataframe(model::Type, body::String)::DataFrame

    return _file_list_table(body);
end

"""
    process_events_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 2.0 events file into a table with one row per event.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file.

### Returns
- `DataFrame`: one row per event, with the 61 columns of [`GDELT_EVENT_COLUMNS`](@ref). A column that holds a number, e.g. `GoldsteinScale` or `NumMentions`, is `Union{Missing,Float64}` or `Union{Missing,Int64}`, with `missing` for an empty field. Every other column is a `String`, so a code such as `EventCode` keeps its leading zero.

  A row that does not have 61 fields is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
"""
function process_events_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));
    table = _tabbed_table(text, GDELT_EVENT_COLUMNS);

    return _parse_columns!(table, _GDELT_EVENT_NUMBERS);
end

"""
    process_mentions_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 2.0 mentions file into a table with one row per mention of an event.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file.

### Returns
- `DataFrame`: one row per mention, with the 16 columns of [`GDELT_MENTION_COLUMNS`](@ref). A column that holds a number, e.g. `Confidence` or `MentionDocTone`, is `Union{Missing,Int64}` or `Union{Missing,Float64}`, with `missing` for an empty field. Every other column is a `String`.

  A row that does not have 16 fields is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
"""
function process_mentions_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));
    table = _tabbed_table(text, GDELT_MENTION_COLUMNS);

    return _parse_columns!(table, _GDELT_MENTION_NUMBERS);
end

"""
    process_gkg_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 2.0 Global Knowledge Graph (GKG) file into a table with one row per article.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file.

### Returns
- `DataFrame`: one row per article, with the 27 columns of [`GDELT_GKG_COLUMNS`](@ref). The columns `DATE` and `SourceCollectionIdentifier` are `Union{Missing,Int64}`. Every other column is a `String`. A column that holds a delimited list, e.g. `V2Themes` or `V2Tone`, stays as GDELT wrote it; the GKG codebook gives the delimiters of each column.

  A row that does not have 27 fields is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
"""
function process_gkg_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));
    table = _tabbed_table(text, GDELT_GKG_COLUMNS);

    return _parse_columns!(table, _GDELT_GKG_NUMBERS);
end

"""
    process_v1_events_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 1.0 events file into a table with one row per event.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file.

### Returns
- `DataFrame`: one row per event. The file of a day gives the 58 columns of [`GDELT_V1_EVENT_COLUMNS`](@ref). The file of a month or of a year has no `SOURCEURL`, and gives the first 57 columns. The ZIP entry name identifies a daily, monthly, or annual export. A column that holds a number is `Union{Missing,Int64}` or `Union{Missing,Float64}`, and every other column is a `String`.

  A row with the wrong number of fields for the archive is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
"""
function process_v1_events_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    reader = ZipReader(body);
    name = _single_entry_name(reader);
    text = _valid_text(zip_readentry(reader, name));

    # a daily export includes SOURCEURL, and the older monthly and annual files omit it -
    width = 58;
    if (occursin(r"^(?:[0-9]{4}|[0-9]{6})\.csv$"i, basename(name)) == true)
        width = 57;
    elseif (occursin(r"^[0-9]{8}\.export\.csv$"i, basename(name)) == false)
        width = _archive_width(text, (58, 57));
    end
    columns = GDELT_V1_EVENT_COLUMNS;
    if (width == 57)
        columns = GDELT_V1_EVENT_COLUMNS[1:(end - 1)];
    end
    table = _tabbed_table(text, columns);

    return _parse_columns!(table, _GDELT_EVENT_NUMBERS);
end

"""
    process_v1_gkg_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 1.0 Global Knowledge Graph (GKG) file into a table.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file with a header row.

### Returns
- `DataFrame`: one row per row of the file, with the 11 columns of [`GDELT_V1_GKG_COLUMNS`](@ref). The header row of the file is not a row of the table. The columns `DATE` and `NUMARTS` are `Union{Missing,Int64}`. Every other column is a `String`, and a column that holds a delimited list, e.g. `THEMES`, stays as GDELT wrote it.

  A row that does not have 11 fields is left out, and `metadata(table, "malformed_rows")` gives the number of such rows.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
- `GdeltError`: when the first row of the file is not the header row of [`GDELT_V1_GKG_COLUMNS`](@ref).
"""
function process_v1_gkg_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));
    table = _tabbed_table(_without_header(text, GDELT_V1_GKG_COLUMNS), GDELT_V1_GKG_COLUMNS);

    return _parse_columns!(table, _GDELT_V1_GKG_NUMBERS);
end

"""
    process_v1_gkg_counts_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a GDELT 1.0 GKG counts file into a table with one row per count.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a zip that holds one tab-delimited file with a header row.

### Returns
- `DataFrame`: one row per count, with the 15 columns of [`GDELT_V1_GKG_COUNT_COLUMNS`](@ref). The header row of the file is not a row of the table. The columns `DATE`, `NUMARTS`, `NUMBER`, and `GEO_TYPE` are `Union{Missing,Int64}`, and the columns `GEO_LAT` and `GEO_LONG` are `Union{Missing,Float64}`. Every other column is a `String`.

  A row that does not have 15 fields is left out, and `metadata(table, "malformed_rows")` gives the number of such rows.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
- `GdeltError`: when the first row of the file is not the header row of [`GDELT_V1_GKG_COUNT_COLUMNS`](@ref).
"""
function process_v1_gkg_counts_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));
    table = _tabbed_table(_without_header(text, GDELT_V1_GKG_COUNT_COLUMNS), GDELT_V1_GKG_COUNT_COLUMNS);

    return _parse_columns!(table, _GDELT_V1_GKG_COUNT_NUMBERS);
end

"""
    process_json_lines_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a JSON-lines file of a GDELT dataset into a table with one row per line.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a gzipped file with one JSON object per line.

### Returns
- `DataFrame`: one row per line of the file, and one column per key, in the order in which the keys first appear in the file. So the keys of the file are the names of the columns, and the docstring of each model lists them.

  A row has `missing` in the column of a key that its line lacks, and in the column of a key whose value is `null`. A column whose values are all text is `String`, a column of whole numbers is `Int64`, a column of other numbers is `Float64` when conversion preserves each integer, and a column of `true` and `false` is `Bool`, each joined with `Missing` when a row lacks the value. A nested value, a list or an object, is kept as the JSON parser read it, in a column of the type `Any`.

  A line that is not a JSON object is left out, and `metadata(table, "malformed_rows")` gives the number of such lines. A file with no lines gives a table with no rows and no columns. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.
"""
function process_json_lines_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    return _json_lines_table(_valid_text(_gunzip(body)));
end

"""
    process_tabbed_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a tab-delimited file of a GDELT dataset into a table with one row per line.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, which names the columns of the file: the Global Frontpage Graph, the Web News NGrams, the Television News NGrams, the Television News NGrams 2.0, or the Radio News NGrams.
- `body::Vector{UInt8}`: the response body, a gzipped tab-delimited file with no header row.

### Returns
- `DataFrame`: one row per line of the file, with the columns of the dataset, e.g. [`GDELT_WEB_NGRAM_COLUMNS`](@ref) for a `MyGdeltWebNGramsFileEndpointModel`. The docstring of each model names its constant. A column that holds a number is `Union{Missing,Int64}` or `Union{Missing,Float64}`: `DATE`, `COUNT`, `CHARLEN`, `LinkID`, and `LinkPercentMaxID`. Every other column is a `String`.

  A row with another number of fields than the columns is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. A file with no rows gives a table with no rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `model` is not one of the models listed under Arguments.
"""
function process_tabbed_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    columns = _file_columns(model);
    table = _tabbed_table(_valid_text(_gunzip(body)), columns);

    return _parse_columns!(table, _file_numbers(model));
end

"""
    process_visual_gkg_file_response_dataframe(model::Type, body::Vector{UInt8}) -> DataFrame

Turn a file of the Visual Global Knowledge Graph (VGKG) into a table with one row per image.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::Vector{UInt8}`: the response body, a gzipped tab-delimited file with no header row.

### Returns
- `DataFrame`: one row per image, with the columns of [`GDELT_VISUAL_GKG_COLUMNS`](@ref) present in the archive. The earliest layout has nine columns through `OCR`. The 11-column layout adds `LangHints` and `RawJSON`. The 12-column layout also includes `WidthHeight` before `RawJSON`. The most common supported row width determines the layout. The column `DATE` is `Union{Missing,Int64}`. Every other column is a `String`, and a column that holds a delimited list, e.g. `Labels`, stays as GDELT wrote it.

  A row with the wrong number of fields for the archive is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.
"""
function process_visual_gkg_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_gunzip(body));

    width = _archive_width(text, (12, 11, 9));
    columns = GDELT_VISUAL_GKG_COLUMNS;
    if (width == 9)
        columns = GDELT_VISUAL_GKG_COLUMNS[1:9];
    elseif (width == 11)
        columns = vcat(GDELT_VISUAL_GKG_COLUMNS[1:10], ["RawJSON"]);
    end
    table = _tabbed_table(text, columns);

    return _parse_columns!(table, _GDELT_VISUAL_GKG_NUMBERS);
end

"""
    process_lookup_response_dataframe(model::Type, body::String) -> DataFrame

Turn a GDELT lookup table into a table with one row per entry.

### Arguments
- `model::Type`: the type of the endpoint model that made the request, which names the columns of the lookup table.
- `body::String`: the response body, a tab-delimited table.

### Returns
- `DataFrame`: one row per entry, with the columns of the lookup table:
    - `MyGdeltThemesLookupEndpointModel`: `theme::String` and `count::Union{Missing,Int64}`.
    - `MyGdeltCountriesLookupEndpointModel` and `MyGdeltLanguagesLookupEndpointModel`: `code::String` and `name::String`.
    - `MyGdeltImageTagsLookupEndpointModel` and `MyGdeltImageWebTagsLookupEndpointModel`: `tag::String` and `count::Union{Missing,Int64}`.
    - `MyGdeltGcamCodebookLookupEndpointModel`: the 8 columns of [`GDELT_GCAM_COLUMNS`](@ref), where `DictionaryID` and `DimensionID` are `Union{Missing,Int64}` and every other column is a `String`. The header row of the codebook is not a row of the table.

  A row with another number of fields than the columns is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8, which the GCAM codebook holds, are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `model` is not the model of a lookup table.
- `GdeltError`: when the first row of the GCAM codebook is not the header row of [`GDELT_GCAM_COLUMNS`](@ref).
"""
function process_lookup_response_dataframe(model::Type, body::String)::DataFrame

    columns = _file_columns(model);
    text = _valid_text(Vector{UInt8}(body));

    # the GCAM codebook is the one lookup table that starts with a header row -
    if (model === MyGdeltGcamCodebookLookupEndpointModel)
        text = _without_header(text, columns);
    end
    table = _tabbed_table(text, columns);

    return _parse_columns!(table, _file_numbers(model));
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #

# === THE DEFAULT HANDLER OF EACH ENDPOINT BELOW HERE ======================== #

# DOC 2.0 -
_default_handler(m::Type{MyGdeltDocArticleListEndpointModel}, r::String) =
    process_articles_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocImageCollageEndpointModel}, r::String) =
    process_images_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocImageCollageInfoEndpointModel}, r::String) =
    process_images_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocImageCollageShareEndpointModel}, r::String) =
    process_images_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineVolumeEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, r::String) =
    process_timeline_raw_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, r::String) =
    process_timeline_info_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineToneEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineLanguageEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocToneChartEndpointModel}, r::String) =
    process_tonechart_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);

# Context 2.0 -
_default_handler(m::Type{MyGdeltContextArticleListEndpointModel}, r::String) =
    process_context_articles_response_dataframe(m, r);

# TV 2.0 -
_default_handler(m::Type{MyGdeltTelevisionClipGalleryEndpointModel}, r::String) =
    process_clips_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionShowChartEndpointModel}, r::String) =
    process_chart_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionStationChartEndpointModel}, r::String) =
    process_chart_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionStationDetailsEndpointModel}, r::String) =
    process_stations_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionTimelineVolumeEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionTimelineVolumeStreamEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionTrendingTopicsEndpointModel}, r::String) =
    process_trending_topics_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionWordCloudEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);

# TV AI -
_default_handler(m::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}, r::String) =
    process_entities_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}, r::String) =
    process_clips_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIShowChartEndpointModel}, r::String) =
    process_chart_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIStationChartEndpointModel}, r::String) =
    process_chart_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}, r::String) =
    process_stations_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAITimelineVolumeEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAITimelineVolumeStreamEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel}, r::String) =
    process_timeline_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}, r::String) =
    process_entities_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIWordCloudAsrEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIWordCloudCapEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIWordCloudCapNlpEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIWordCloudOcrEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionAIWordCloudVisualEndpointModel}, r::String) =
    process_wordcloud_response_dataframe(m, r);

# GKG GeoJSON 1.0 -
_default_handler(m::Type{MyGdeltGkgGeoJsonEndpointModel}, r::String) =
    process_geojson_response_dataframe(m, r);


# GDELT 2.0 file feeds -
_default_handler(m::Type{MyGdeltLatestFilesEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltMasterFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltEventsFileEndpointModel}, r::Vector{UInt8}) =
    process_events_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltMentionsFileEndpointModel}, r::Vector{UInt8}) =
    process_mentions_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltGkgFileEndpointModel}, r::Vector{UInt8}) =
    process_gkg_file_response_dataframe(m, r);

# GDELT 1.0 file feeds -
_default_handler(m::Type{MyGdeltV1EventsFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltV1GkgFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltV1EventsFileEndpointModel}, r::Vector{UInt8}) =
    process_v1_events_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltV1GkgFileEndpointModel}, r::Vector{UInt8}) =
    process_v1_gkg_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltV1GkgCountsFileEndpointModel}, r::Vector{UInt8}) =
    process_v1_gkg_counts_file_response_dataframe(m, r);

# the graphs that GDELT writes each minute -
_default_handler(m::Type{MyGdeltQuotationGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltEmbeddedMetadataGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltRelationshipGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDifferenceGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltWebNGrams3FileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltArticleListFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);

# the Global Frontpage Graph, the Global Geographic Graph, and the Global Entity Graph -
_default_handler(m::Type{MyGdeltFrontpageGraphLatestFilesEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltFrontpageGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltGeographicGraphFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltGeographicGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltEntityGraphFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltEntityGraphFileEndpointModel}, r::Vector{UInt8}) =
    process_json_lines_file_response_dataframe(m, r);

# the Web NGrams, and the ngrams of television and radio news -
_default_handler(m::Type{MyGdeltWebNGramsLatestFilesEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltWebNGramsFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltWebNGramsFileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltWebCharGramsFileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionNGramsFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionNGramsFileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionNGrams2FileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltTelevisionNGrams2FileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltRadioNGramsFileListEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltRadioNGramsFileEndpointModel}, r::Vector{UInt8}) =
    process_tabbed_file_response_dataframe(m, r);

# the Visual Global Knowledge Graph -
_default_handler(m::Type{MyGdeltVisualGkgLatestFilesEndpointModel}, r::String) =
    process_file_list_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltVisualGkgFileEndpointModel}, r::Vector{UInt8}) =
    process_visual_gkg_file_response_dataframe(m, r);

# the lookup tables -
_default_handler(m::Type{MyGdeltThemesLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltCountriesLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltLanguagesLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltImageTagsLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltImageWebTagsLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltGcamCodebookLookupEndpointModel}, r::String) =
    process_lookup_response_dataframe(m, r);

# === THE DEFAULT HANDLER OF EACH ENDPOINT ABOVE HERE ======================== #
