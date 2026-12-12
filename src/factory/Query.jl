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

# DOC 2.0, mode ImageCollage -
function _assert_endpoint(model::MyGdeltDocImageCollageEndpointModel)::MyGdeltDocImageCollageEndpointModel

    name = "MyGdeltDocImageCollageEndpointModel";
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

# DOC 2.0, mode ImageCollageInfo -
function _assert_endpoint(model::MyGdeltDocImageCollageInfoEndpointModel)::MyGdeltDocImageCollageInfoEndpointModel

    name = "MyGdeltDocImageCollageInfoEndpointModel";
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

# DOC 2.0, mode ImageCollageShare -
function _assert_endpoint(model::MyGdeltDocImageCollageShareEndpointModel)::MyGdeltDocImageCollageShareEndpointModel

    name = "MyGdeltDocImageCollageShareEndpointModel";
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

# DOC 2.0, mode TimelineVol -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeEndpointModel)::MyGdeltDocTimelineVolumeEndpointModel

    name = "MyGdeltDocTimelineVolumeEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineVolRaw -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeRawEndpointModel)::MyGdeltDocTimelineVolumeRawEndpointModel

    name = "MyGdeltDocTimelineVolumeRawEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineVolInfo -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeInfoEndpointModel)::MyGdeltDocTimelineVolumeInfoEndpointModel

    name = "MyGdeltDocTimelineVolumeInfoEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineTone -
function _assert_endpoint(model::MyGdeltDocTimelineToneEndpointModel)::MyGdeltDocTimelineToneEndpointModel

    name = "MyGdeltDocTimelineToneEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineLang -
function _assert_endpoint(model::MyGdeltDocTimelineLanguageEndpointModel)::MyGdeltDocTimelineLanguageEndpointModel

    name = "MyGdeltDocTimelineLanguageEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineSourceCountry -
function _assert_endpoint(model::MyGdeltDocTimelineSourceCountryEndpointModel)::MyGdeltDocTimelineSourceCountryEndpointModel

    name = "MyGdeltDocTimelineSourceCountryEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode ToneChart -
function _assert_endpoint(model::MyGdeltDocToneChartEndpointModel)::MyGdeltDocToneChartEndpointModel

    name = "MyGdeltDocToneChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# DOC 2.0, mode WordCloudImageTags -
function _assert_endpoint(model::MyGdeltDocWordCloudImageTagsEndpointModel)::MyGdeltDocWordCloudImageTagsEndpointModel

    name = "MyGdeltDocWordCloudImageTagsEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# DOC 2.0, mode WordCloudImageWebTags -
function _assert_endpoint(model::MyGdeltDocWordCloudImageWebTagsEndpointModel)::MyGdeltDocWordCloudImageWebTagsEndpointModel

    name = "MyGdeltDocWordCloudImageWebTagsEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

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

"""
    build(model::Type{MyGdeltDocImageCollageEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageEndpointModel

Build the endpoint model for the `ImageCollage` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images of the articles that match a query, for the images that the GDELT Visual Global Knowledge Graph (VGKG) processed, one row per image.

### Arguments
- `model::Type{MyGdeltDocImageCollageEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageEndpointModel

    name = "MyGdeltDocImageCollageEndpointModel";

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
    url(client::GdeltClient, model::MyGdeltDocImageCollageEndpointModel) -> String

Build the URL string for the `ImageCollage` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images of the articles that match a query, for the images that the GDELT Visual Global Knowledge Graph (VGKG) processed, one row per image.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollage&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollage");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocImageCollageInfoEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageInfoEndpointModel

Build the endpoint model for the `ImageCollageInfo` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images of the `ImageCollage` mode, and for each image how often the image was seen on the web and the web pages that showed the image.

### Arguments
- `model::Type{MyGdeltDocImageCollageInfoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageInfoEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageInfoEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageInfoEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageInfoEndpointModel

    name = "MyGdeltDocImageCollageInfoEndpointModel";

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
    url(client::GdeltClient, model::MyGdeltDocImageCollageInfoEndpointModel) -> String

Build the URL string for the `ImageCollageInfo` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images of the `ImageCollage` mode, and for each image how often the image was seen on the web and the web pages that showed the image.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageInfoEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollageinfo&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageInfoEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageInfoEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollageinfo");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocImageCollageShareEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageShareEndpointModel

Build the endpoint model for the `ImageCollageShare` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images that the articles that match a query name for social media, one row per image, with the address of the article.

### Arguments
- `model::Type{MyGdeltDocImageCollageShareEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageShareEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageShareEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageShareEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageShareEndpointModel

    name = "MyGdeltDocImageCollageShareEndpointModel";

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
    url(client::GdeltClient, model::MyGdeltDocImageCollageShareEndpointModel) -> String

Build the URL string for the `ImageCollageShare` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images that the articles that match a query name for social media, one row per image, with the address of the article.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageShareEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollageshare&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageShareEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageShareEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollageshare");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeEndpointModel

Build the endpoint model for the `TimelineVol` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, as a percent of all the coverage that GDELT monitored in each time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeEndpointModel

    name = "MyGdeltDocTimelineVolumeEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeEndpointModel) -> String

Build the URL string for the `TimelineVol` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, as a percent of all the coverage that GDELT monitored in each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevol&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevol");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeRawEndpointModel

Build the endpoint model for the `TimelineVolRaw` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the number of articles that match a query in each time step, with the number of all the articles that GDELT monitored in that time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeRawEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeRawEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeRawEndpointModel

    name = "MyGdeltDocTimelineVolumeRawEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeRawEndpointModel) -> String

Build the URL string for the `TimelineVolRaw` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the number of articles that match a query in each time step, with the number of all the articles that GDELT monitored in that time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeRawEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevolraw&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeRawEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeRawEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolraw");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeInfoEndpointModel

Build the endpoint model for the `TimelineVolInfo` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume timeline of the `TimelineVol` mode, with the most relevant articles of each time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeInfoEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeInfoEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeInfoEndpointModel

    name = "MyGdeltDocTimelineVolumeInfoEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeInfoEndpointModel) -> String

Build the URL string for the `TimelineVolInfo` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume timeline of the `TimelineVol` mode, with the most relevant articles of each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeInfoEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevolinfo&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeInfoEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeInfoEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolinfo");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineToneEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineToneEndpointModel

Build the endpoint model for the `TimelineTone` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the average tone of the news coverage that matches a query over time.

### Arguments
- `model::Type{MyGdeltDocTimelineToneEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineToneEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineToneEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineToneEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineToneEndpointModel

    name = "MyGdeltDocTimelineToneEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineToneEndpointModel) -> String

Build the URL string for the `TimelineTone` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the average tone of the news coverage that matches a query over time.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineToneEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinetone&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineToneEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineToneEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinetone");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineLanguageEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineLanguageEndpointModel

Build the endpoint model for the `TimelineLang` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each language of the coverage.

### Arguments
- `model::Type{MyGdeltDocTimelineLanguageEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineLanguageEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineLanguageEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineLanguageEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineLanguageEndpointModel

    name = "MyGdeltDocTimelineLanguageEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineLanguageEndpointModel) -> String

Build the URL string for the `TimelineLang` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, with one series for each language of the coverage.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineLanguageEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinelang&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineLanguageEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineLanguageEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinelang");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineSourceCountryEndpointModel

Build the endpoint model for the `TimelineSourceCountry` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each country of the outlets.

### Arguments
- `model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineSourceCountryEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineSourceCountryEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineSourceCountryEndpointModel

    name = "MyGdeltDocTimelineSourceCountryEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineSourceCountryEndpointModel) -> String

Build the URL string for the `TimelineSourceCountry` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, with one series for each country of the outlets.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineSourceCountryEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinesourcecountry&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineSourceCountryEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineSourceCountryEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinesourcecountry");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocToneChartEndpointModel}, data::NamedTuple) -> MyGdeltDocToneChartEndpointModel

Build the endpoint model for the `ToneChart` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns a histogram of the tone of the articles that match a query: the number of articles in each tone bin, with the top articles of each bin.

### Arguments
- `model::Type{MyGdeltDocToneChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocToneChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocToneChartEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocToneChartEndpointModel}, data::NamedTuple)::MyGdeltDocToneChartEndpointModel

    name = "MyGdeltDocToneChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocToneChartEndpointModel) -> String

Build the URL string for the `ToneChart` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, a histogram of the tone of the articles that match a query: the number of articles in each tone bin, with the top articles of each bin.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocToneChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=tonechart&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocToneChartEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocToneChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "tonechart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, data::NamedTuple) -> MyGdeltDocWordCloudImageTagsEndpointModel

Build the endpoint model for the `WordCloudImageTags` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the tags that the GDELT Visual Global Knowledge Graph (VGKG) gave most often to the images of the articles that match a query.

### Arguments
- `model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocWordCloudImageTagsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocWordCloudImageTagsEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, data::NamedTuple)::MyGdeltDocWordCloudImageTagsEndpointModel

    name = "MyGdeltDocWordCloudImageTagsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocWordCloudImageTagsEndpointModel) -> String

Build the URL string for the `WordCloudImageTags` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the tags that the GDELT Visual Global Knowledge Graph (VGKG) gave most often to the images of the articles that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocWordCloudImageTagsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=wordcloudimagetags&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocWordCloudImageTagsEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocWordCloudImageTagsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudimagetags");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, data::NamedTuple) -> MyGdeltDocWordCloudImageWebTagsEndpointModel

Build the endpoint model for the `WordCloudImageWebTags` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the tags that web pages gave most often to the images of the articles that match a query.

### Arguments
- `model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocWordCloudImageWebTagsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocWordCloudImageWebTagsEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, data::NamedTuple)::MyGdeltDocWordCloudImageWebTagsEndpointModel

    name = "MyGdeltDocWordCloudImageWebTagsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocWordCloudImageWebTagsEndpointModel) -> String

Build the URL string for the `WordCloudImageWebTags` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the tags that web pages gave most often to the images of the articles that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocWordCloudImageWebTagsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=wordcloudimagewebtags&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocWordCloudImageWebTagsEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocWordCloudImageWebTagsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudimagewebtags");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

# === DOC 2.0 ABOVE HERE ===================================================== #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
