# =============================================================================
# GdeltSDK | the build(...) and url(...) methods of the file feeds
# =============================================================================
# One build method, one _assert_endpoint method, and one url method for each
# model in src/types/Files.jl. Every address is on the host of the files,
# client.data_base_url.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the folder of the GDELT 2.0 files -
const _GDELT_V2_PATH = "/gdeltv2";

"""
    _translation_part(translated::Bool) -> String

The part that the name of a GDELT 2.0 file has after its stamp when the file is
of the translated articles: `".translation"`, or `""` for the English articles.
"""
function _translation_part(translated::Bool)::String

    if (translated == true)
        return ".translation";
    end

    return "";
end

# === THE CHECKS OF EACH MODEL BELOW HERE ==================================== #

# GDELT 2.0, the latest files -
function _assert_endpoint(model::MyGdeltLatestFilesEndpointModel)::MyGdeltLatestFilesEndpointModel

    # the one field is true or false, and has nothing more to check -
    return model;
end

# GDELT 2.0, the master file list -
function _assert_endpoint(model::MyGdeltMasterFileListEndpointModel)::MyGdeltMasterFileListEndpointModel

    name = "MyGdeltMasterFileListEndpointModel";
    _assert_built(model, name);

    # the window ends after it starts -
    _assert_time_window(model.start, model.stop, name);

    return model;
end

# GDELT 2.0, an events file -
function _assert_endpoint(model::MyGdeltEventsFileEndpointModel)::MyGdeltEventsFileEndpointModel

    name = "MyGdeltEventsFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the batch: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# GDELT 2.0, a mentions file -
function _assert_endpoint(model::MyGdeltMentionsFileEndpointModel)::MyGdeltMentionsFileEndpointModel

    name = "MyGdeltMentionsFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the batch: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# GDELT 2.0, a GKG file -
function _assert_endpoint(model::MyGdeltGkgFileEndpointModel)::MyGdeltGkgFileEndpointModel

    name = "MyGdeltGkgFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the batch: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# === THE CHECKS OF EACH MODEL ABOVE HERE ==================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #

# === THE GDELT 2.0 FILE LISTS BELOW HERE ==================================== #
"""
    build(model::Type{MyGdeltLatestFilesEndpointModel}, data::NamedTuple) -> MyGdeltLatestFilesEndpointModel

Build the endpoint model for the list of the latest GDELT 2.0 files from `data`, and check every value.
This endpoint returns the three files of the newest batch.

### Arguments
- `model::Type{MyGdeltLatestFilesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `translated::Bool` (optional): `true` for the newest batch of the translated articles. The default is `false`.

  The call `build(MyGdeltLatestFilesEndpointModel)` builds the model with the default.

### Returns
- `MyGdeltLatestFilesEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key other than `translated`, or when `translated` is not `true` or `false`.

### Example
```julia
model = build(MyGdeltLatestFilesEndpointModel);
```
"""
function build(model::Type{MyGdeltLatestFilesEndpointModel}, data::NamedTuple)::MyGdeltLatestFilesEndpointModel

    name = "MyGdeltLatestFilesEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.translated = _default_value(data, :translated, Bool, false, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltLatestFilesEndpointModel) -> String

Build the URL string for the list of the latest GDELT 2.0 files.
An HTTP GET call to this URL returns three lines of text, one for each file of the newest batch.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltLatestFilesEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv2/lastupdate.txt"`,
  or `"https://data.gdeltproject.org/gdeltv2/lastupdate-translation.txt"` when `model.translated` is `true`.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltLatestFilesEndpointModel);
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltLatestFilesEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    if (model.translated == true)
        return client.data_base_url * _GDELT_V2_PATH * "/lastupdate-translation.txt";
    end

    return client.data_base_url * _GDELT_V2_PATH * "/lastupdate.txt";
end

"""
    build(model::Type{MyGdeltMasterFileListEndpointModel}, data::NamedTuple) -> MyGdeltMasterFileListEndpointModel

Build the endpoint model for the list of every GDELT 2.0 file from `data`, and check every value.
This endpoint returns every events, mentions, and GKG file that GDELT 2.0 has published.

### Arguments
- `model::Type{MyGdeltMasterFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `translated::Bool` (optional): `true` for the files of the translated articles. The default is `false`.
    - `start::DateTime` (optional): keep the files whose time is `start` or later, in UTC.
    - `stop::DateTime` (optional): keep the files whose time is `stop` or earlier, in UTC.

  The call `build(MyGdeltMasterFileListEndpointModel)` builds the model with no window, which asks for the whole list of about 130 MB.

### Returns
- `MyGdeltMasterFileListEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when `stop` is before `start`.

### Example
```julia
using Dates
model = build(MyGdeltMasterFileListEndpointModel, (start = DateTime(2026, 12, 1), stop = DateTime(2026, 12, 2)));
```
"""
function build(model::Type{MyGdeltMasterFileListEndpointModel}, data::NamedTuple)::MyGdeltMasterFileListEndpointModel

    name = "MyGdeltMasterFileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.translated = _default_value(data, :translated, Bool, false, name);
    endpoint.start = _optional_value(data, :start, DateTime, name);
    endpoint.stop = _optional_value(data, :stop, DateTime, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltMasterFileListEndpointModel) -> String

Build the URL string for the list of every GDELT 2.0 file.
An HTTP GET call to this URL returns one line of text for each file that GDELT 2.0 has published.
The `start` and the `stop` of the model are not part of the URL: the [`api`](@ref) method applies the window to the lines that GDELT returns.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltMasterFileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv2/masterfilelist.txt"`,
  or `"https://data.gdeltproject.org/gdeltv2/masterfilelist-translation.txt"` when `model.translated` is `true`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stop` is before `model.start`.

### Example
```julia
using Dates
client = GdeltClient();
model = build(MyGdeltMasterFileListEndpointModel, (start = DateTime(2026, 12, 1), stop = DateTime(2026, 12, 2)));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltMasterFileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    if (model.translated == true)
        return client.data_base_url * _GDELT_V2_PATH * "/masterfilelist-translation.txt";
    end

    return client.data_base_url * _GDELT_V2_PATH * "/masterfilelist.txt";
end

# === THE GDELT 2.0 FILE LISTS ABOVE HERE ==================================== #

# === THE GDELT 2.0 FILES BELOW HERE ========================================= #
"""
    build(model::Type{MyGdeltEventsFileEndpointModel}, data::NamedTuple) -> MyGdeltEventsFileEndpointModel

Build the endpoint model for a GDELT 2.0 events file from `data`, and check every value.
This endpoint returns the events that GDELT coded from the articles of one quarter hour.

### Arguments
- `model::Type{MyGdeltEventsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `stamp::String` (required): the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `translated::Bool` (optional): `true` for the events of the translated articles. The default is `false`.

### Returns
- `MyGdeltEventsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `stamp` is missing, when `stamp` is not 14 digits that name a real time, or when `translated` is not `true` or `false`.

### Example
```julia
model = build(MyGdeltEventsFileEndpointModel, (stamp = "20261212141500",));
```
"""
function build(model::Type{MyGdeltEventsFileEndpointModel}, data::NamedTuple)::MyGdeltEventsFileEndpointModel

    name = "MyGdeltEventsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);
    endpoint.translated = _default_value(data, :translated, Bool, false, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltEventsFileEndpointModel) -> String

Build the URL string for a GDELT 2.0 events file.
An HTTP GET call to this URL returns a zip that holds one tab-delimited file of events.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltEventsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv2/20261212141500.export.CSV.zip"`,
  or `"https://data.gdeltproject.org/gdeltv2/20261212141500.translation.export.CSV.zip"` when `model.translated` is `true`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stamp` is not 14 digits that name a real time.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltEventsFileEndpointModel, (stamp = "20261212141500",));
events = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltEventsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * _GDELT_V2_PATH * "/" * model.stamp *
        _translation_part(model.translated) * ".export.CSV.zip";
end

"""
    build(model::Type{MyGdeltMentionsFileEndpointModel}, data::NamedTuple) -> MyGdeltMentionsFileEndpointModel

Build the endpoint model for a GDELT 2.0 mentions file from `data`, and check every value.
This endpoint returns the mentions of events in the articles of one quarter hour.

### Arguments
- `model::Type{MyGdeltMentionsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `stamp::String` (required): the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `translated::Bool` (optional): `true` for the mentions in the translated articles. The default is `false`.

### Returns
- `MyGdeltMentionsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `stamp` is missing, when `stamp` is not 14 digits that name a real time, or when `translated` is not `true` or `false`.

### Example
```julia
model = build(MyGdeltMentionsFileEndpointModel, (stamp = "20261212141500",));
```
"""
function build(model::Type{MyGdeltMentionsFileEndpointModel}, data::NamedTuple)::MyGdeltMentionsFileEndpointModel

    name = "MyGdeltMentionsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);
    endpoint.translated = _default_value(data, :translated, Bool, false, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltMentionsFileEndpointModel) -> String

Build the URL string for a GDELT 2.0 mentions file.
An HTTP GET call to this URL returns a zip that holds one tab-delimited file of mentions.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltMentionsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv2/20261212141500.mentions.CSV.zip"`,
  or `"https://data.gdeltproject.org/gdeltv2/20261212141500.translation.mentions.CSV.zip"` when `model.translated` is `true`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stamp` is not 14 digits that name a real time.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltMentionsFileEndpointModel, (stamp = "20261212141500",));
mentions = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltMentionsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * _GDELT_V2_PATH * "/" * model.stamp *
        _translation_part(model.translated) * ".mentions.CSV.zip";
end

"""
    build(model::Type{MyGdeltGkgFileEndpointModel}, data::NamedTuple) -> MyGdeltGkgFileEndpointModel

Build the endpoint model for a GDELT 2.0 Global Knowledge Graph (GKG) file from `data`, and check every value.
This endpoint returns the articles of one quarter hour, with what GDELT found in each article.

### Arguments
- `model::Type{MyGdeltGkgFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `stamp::String` (required): the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `translated::Bool` (optional): `true` for the translated articles. The default is `false`.

### Returns
- `MyGdeltGkgFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `stamp` is missing, when `stamp` is not 14 digits that name a real time, or when `translated` is not `true` or `false`.

### Example
```julia
model = build(MyGdeltGkgFileEndpointModel, (stamp = "20261212141500",));
```
"""
function build(model::Type{MyGdeltGkgFileEndpointModel}, data::NamedTuple)::MyGdeltGkgFileEndpointModel

    name = "MyGdeltGkgFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);
    endpoint.translated = _default_value(data, :translated, Bool, false, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltGkgFileEndpointModel) -> String

Build the URL string for a GDELT 2.0 Global Knowledge Graph (GKG) file.
An HTTP GET call to this URL returns a zip that holds one tab-delimited file of articles.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltGkgFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv2/20261212141500.gkg.csv.zip"`,
  or `"https://data.gdeltproject.org/gdeltv2/20261212141500.translation.gkg.csv.zip"` when `model.translated` is `true`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stamp` is not 14 digits that name a real time.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltGkgFileEndpointModel, (stamp = "20261212141500",));
articles = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltGkgFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * _GDELT_V2_PATH * "/" * model.stamp *
        _translation_part(model.translated) * ".gkg.csv.zip";
end

# === THE GDELT 2.0 FILES ABOVE HERE ========================================= #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
