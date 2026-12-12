# =============================================================================
# GdeltSDK | the handlers
# =============================================================================
# A handler turns the body of a GDELT response into a table. The api(...)
# method calls a handler as handler(model, body), where model is the type of
# the endpoint model and body is the response body.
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

# the form of a time in the JSON of the query APIs, e.g. 20261212T013000Z -
const _GDELT_JSON_TIME_FORMAT = dateformat"yyyymmddTHHMMSSZ";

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
    _text_value(entry::AbstractDict, key::String) -> String

The value that `entry` holds under `key`, as text, or `""` when `entry` does
not have the key.
"""
function _text_value(entry::AbstractDict, key::String)::String

    return string(get(entry, key, ""));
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
    articles = get(payload, "articles", Any[]);

    # the columns, in the order of GDELT's JSON -
    table = DataFrame(url = String[], url_mobile = String[], title = String[],
        seendate = DateTime[], socialimage = String[], domain = String[],
        language = String[], sourcecountry = String[]);

    for article ∈ articles
        push!(table, (
            url = _text_value(article, "url"),
            url_mobile = _text_value(article, "url_mobile"),
            title = _text_value(article, "title"),
            seendate = DateTime(_text_value(article, "seendate"), _GDELT_JSON_TIME_FORMAT),
            socialimage = _text_value(article, "socialimage"),
            domain = _text_value(article, "domain"),
            language = _text_value(article, "language"),
            sourcecountry = _text_value(article, "sourcecountry"),
        ));
    end

    return table;
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #

# === THE DEFAULT HANDLER OF EACH ENDPOINT BELOW HERE ======================== #

# DOC 2.0 -
_default_handler(m::Type{MyGdeltDocArticleListEndpointModel}, r::String) =
    process_articles_response_dataframe(m, r);

# === THE DEFAULT HANDLER OF EACH ENDPOINT ABOVE HERE ======================== #
