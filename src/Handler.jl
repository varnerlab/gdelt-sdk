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

# an image that an article names for social media -
const _GDELT_SHARED_IMAGE_COLUMNS = ["imageurl" => String, "sourcearticleurl" => String];

# a time step of a timeline, and the two timelines whose time steps hold more -
const _GDELT_TIMELINE_COLUMNS = ["series" => String, "date" => DateTime, "value" => Float64];
const _GDELT_TIMELINE_RAW_COLUMNS = vcat(_GDELT_TIMELINE_COLUMNS, ["norm" => Float64]);
const _GDELT_TIMELINE_INFO_COLUMNS = vcat(_GDELT_TIMELINE_COLUMNS, ["toparts" => Any]);

# a tone bin of a tone chart, and a word of a word cloud -
const _GDELT_TONECHART_COLUMNS = ["bin" => Int64, "count" => Int64, "toparts" => Any];
const _GDELT_WORDCLOUD_COLUMNS = ["label" => String, "count" => Float64];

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

"""
    _json_body(model::Type, body::String) -> Dict{String,Any}

Parse the JSON object that a query API returned. A blank body gives an empty
dictionary.

GDELT sends some errors with HTTP `200` and a body of plain text, e.g. for a
query that GDELT cannot read. Such a body is not a JSON object, so this function
throws a [`GdeltError`](@ref) that holds the text. The `url` field of the error
is empty; [`api`](@ref) fills in the address.

### Throws
- `GdeltError`: when `body` is not a JSON object.
"""
function _json_body(model::Type, body::String)::Dict{String,Any}

    if (isempty(strip(body)) == true)
        return Dict{String,Any}();
    end

    # anything that does not parse is a message from GDELT, not a result -
    parsed = nothing;
    try
        parsed = JSON.parse(body);
    catch
        parsed = nothing;
    end

    if (isa(parsed, Dict{String,Any}) == false)
        throw(GdeltError(200, "", first(strip(body), _MESSAGE_LENGTH)));
    end

    return parsed;
end

"""
    _json_datetime(text::AbstractString) -> Union{Nothing,DateTime}

The time that `text` names, in UTC, or `nothing` when `text` is in neither of
the two forms that the query APIs write: `20261212T013000Z` and
`2024-09-05T16:28:06Z`.
"""
function _json_datetime(text::AbstractString)::Union{Nothing,DateTime}

    time = tryparse(DateTime, text, _GDELT_JSON_TIME_FORMAT);
    if (isnothing(time) == true)
        time = tryparse(DateTime, text, _GDELT_JSON_CLIP_TIME_FORMAT);
    end

    return time;
end

"""
    _typed_field(entry::AbstractDict, key::String, kind::Type)

The value that `entry` holds under `key`, as a `kind`, where `kind` is the type
of a column: `String`, `Int64`, `Float64`, `DateTime`, or `Any`.

A `String` column takes `""` for a key that `entry` does not have, because
GDELT leaves out some text fields, e.g. the image of an article. A number or a
time that is missing, or that cannot be read, means that GDELT changed the form
of its answer, so the function throws.

### Throws
- `GdeltError`: when `entry` has no number or time under `key`, or holds a value there that is not a `kind`.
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

    # a whole number, which GDELT may write as 3 or as 3.0 -
    if (kind === Int64 && isa(value, Real) == true && isinteger(value) == true)
        return Int64(value);
    end

    if (kind === Float64 && isa(value, Real) == true)
        return Float64(value);
    end

    throw(GdeltError(200, "", "GDELT's answer holds an entry whose $(key) is $(repr(value)), " *
        "which is not a $(kind). GDELT may have changed the form of this answer."));
end

"""
    _entries_table(entries::AbstractVector, columns::Vector{<:Pair}) -> DataFrame

A table with one row per entry of `entries`, where an entry is one JSON object
of a GDELT answer. Each of `columns` is the key of an entry, which becomes the
name of a column, and the type of that column. No entries give a table with no
rows and the same columns.

### Throws
- `GdeltError`: when an entry is not a JSON object, or holds a value that is not of the type of its column.
"""
function _entries_table(entries::AbstractVector, columns::Vector{<:Pair})::DataFrame

    # the empty columns, each of its type -
    table = DataFrame();
    for (name, kind) ∈ columns
        table[!, name] = kind[];
    end

    # one row per entry -
    for entry ∈ entries

        if (isa(entry, AbstractDict) == false)
            throw(GdeltError(200, "", "GDELT's answer holds the entry $(repr(entry)), which is " *
                "not a JSON object. GDELT may have changed the form of this answer."));
        end

        row = Any[];
        for (name, kind) ∈ columns
            push!(row, _typed_field(entry, name, kind));
        end
        push!(table, row);
    end

    return table;
end

"""
    _json_list(payload::AbstractDict, key::String) -> Vector

The list that the answer `payload` holds under `key`, or an empty list when
`payload` does not have the key, which is how GDELT answers a query that
nothing matches.

### Throws
- `GdeltError`: when the value under `key` is not a list.
"""
function _json_list(payload::AbstractDict, key::String)::Vector

    entries = get(payload, key, Any[]);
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

    payload = _json_body(model, body);

    # put the name of its series into each time step, so a time step is a row -
    steps = Dict{String,Any}[];
    for series ∈ _json_list(payload, "timeline")
        for step ∈ _json_list(series, "data")
            row = Dict{String,Any}(step);
            row["series"] = get(series, "series", "");
            push!(steps, row);
        end
    end
    table = _entries_table(steps, columns);

    # what GDELT says about the query: its title and its time step -
    details = get(payload, "query_details", Dict{String,Any}());
    for (key, value) ∈ details
        if (isa(value, AbstractString) == true)
            metadata!(table, key, String(value); style = :note);
        end
    end

    return table;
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

    payload = _json_body(model, body);

    return _entries_table(_json_list(payload, "articles"), _GDELT_ARTICLE_COLUMNS);
end

"""
    process_shared_images_response_dataframe(model::Type, body::String) -> DataFrame

Turn the answer of the `ImageCollageShare` mode of the DOC 2.0 API into a table
with one row per image.

### Arguments
- `model::Type`: the type of the endpoint model that made the request.
- `body::String`: the response body, a JSON object with the key `imagecollage`.

### Returns
- `DataFrame`: one row per image, with the columns:
    - `imageurl::String`: the address of the image that an article names for social media.
    - `sourcearticleurl::String`: the address of that article.

  The table has no rows when no article matches the query.

### Throws
- `GdeltError`: when `body` is not a JSON object, which is how GDELT reports some errors.
"""
function process_shared_images_response_dataframe(model::Type, body::String)::DataFrame

    payload = _json_body(model, body);

    return _entries_table(_json_list(payload, "imagecollage"), _GDELT_SHARED_IMAGE_COLUMNS);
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
    - `date::DateTime`: the start of the time step, in UTC.
    - `value::Float64`: the value of the series in that time step. Its unit depends on the mode: a percent of all coverage, a number of articles, an average tone, or seconds of airtime.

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
    - `norm::Float64`: the number of all the articles that GDELT monitored in the time step.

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

    payload = _json_body(model, body);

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

    payload = _json_body(model, body);

    return _entries_table(_json_list(payload, "wordcloud"), _GDELT_WORDCLOUD_COLUMNS);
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

  A line that does not name a file is skipped.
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
- `DataFrame`: one row per event. The file of a day gives the 58 columns of [`GDELT_V1_EVENT_COLUMNS`](@ref). The file of a month or of a year has no `SOURCEURL`, and gives the first 57 columns. The handler tells the two apart by the number of fields in the first row. A column that holds a number is `Union{Missing,Int64}` or `Union{Missing,Float64}`, and every other column is a `String`.

  A row with another number of fields than the first row is left out, and `metadata(table, "malformed_rows")` gives the number of such rows. Bytes that are not valid UTF-8 are replaced by `'\ufffd'`.

### Throws
- `ArgumentError`: when `body` is a zip that does not hold one file.
"""
function process_v1_events_file_response_dataframe(model::Type, body::Vector{UInt8})::DataFrame

    text = _valid_text(_unzip_single(body));

    # a file of a month or of a year has 57 fields in a row: no SOURCEURL -
    columns = GDELT_V1_EVENT_COLUMNS;
    if (_field_count(text) == length(GDELT_V1_EVENT_COLUMNS) - 1)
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

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #

# === THE DEFAULT HANDLER OF EACH ENDPOINT BELOW HERE ======================== #

# DOC 2.0 -
_default_handler(m::Type{MyGdeltDocArticleListEndpointModel}, r::String) =
    process_articles_response_dataframe(m, r);
_default_handler(m::Type{MyGdeltDocImageCollageShareEndpointModel}, r::String) =
    process_shared_images_response_dataframe(m, r);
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

# === THE DEFAULT HANDLER OF EACH ENDPOINT ABOVE HERE ======================== #
