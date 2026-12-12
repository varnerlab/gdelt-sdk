# =============================================================================
# GdeltSDK | the build(...) and url(...) methods of the query APIs
# =============================================================================
# One build method, one _assert_endpoint method, and one url method for each
# model in src/types/Query.jl.
#
# The package asks every query API for JSON: each url method sets format=json,
# and the mode of its model. Neither is a field of a model.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the path of the DOC 2.0 API -
const _GDELT_DOC_PATH = "/api/v2/doc/doc";

# the units of a DOC 2.0 timespan -
const _GDELT_DOC_TIMESPAN_UNITS = ["min", "h", "hours", "d", "days", "w", "weeks", "m", "months"];

# the orders that DOC 2.0 sorts a list of articles in -
const _GDELT_DOC_SORTS = ["datedesc", "dateasc", "tonedesc", "toneasc", "hybridrel"];

"""
    _query_options(query::String, mode::String) -> Vector{Pair{String,String}}

The three options that start the query string of every query API request, in
order: the search query, the mode, and `format=json`.
"""
function _query_options(query::String, mode::String)::Vector{Pair{String,String}}

    return ["query" => query, "mode" => mode, "format" => "json"];
end

# === THE CHECKS OF EACH MODEL BELOW HERE ==================================== #

# DOC 2.0, mode ArtList -
function _assert_endpoint(model::MyGdeltDocArticleListEndpointModel)::MyGdeltDocArticleListEndpointModel

    name = "MyGdeltDocArticleListEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 250, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DOC_SORTS, "sort", name);

    return model;
end

# === THE CHECKS OF EACH MODEL ABOVE HERE ==================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #

# === DOC 2.0 BELOW HERE ===================================================== #
"""
    build(model::Type{MyGdeltDocArticleListEndpointModel}, data::NamedTuple) -> MyGdeltDocArticleListEndpointModel

Build the endpoint model for the `ArtList` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the list of the news articles that match a query.

### Arguments
- `model::Type{MyGdeltDocArticleListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of articles to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocArticleListEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 100));
```
"""
function build(model::Type{MyGdeltDocArticleListEndpointModel}, data::NamedTuple)::MyGdeltDocArticleListEndpointModel

    name = "MyGdeltDocArticleListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocArticleListEndpointModel) -> String

Build the URL string for the `ArtList` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns the list of the news articles that match the query, as JSON.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocArticleListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=artlist&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
request_url = url(client, model);
articles = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocArticleListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "artlist");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

# === DOC 2.0 ABOVE HERE ===================================================== #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
