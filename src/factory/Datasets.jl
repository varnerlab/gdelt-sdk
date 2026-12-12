# =============================================================================
# GdeltSDK | the build(...) and url(...) methods of the other datasets
# =============================================================================
# One build method, one _assert_endpoint method, and one url method for each
# model in src/types/Datasets.jl. Every address is on the host of the files,
# client.data_base_url.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the kinds of file of the Web News NGrams and of the Television News NGrams:
# the words, and the two-word phrases -
const _GDELT_WEB_NGRAM_KINDS = ["1gram", "2gram"];
const _GDELT_TV_NGRAM_KINDS = ["1gram", "2gram"];

# the kinds of file of one show, in the Television News NGrams 2.0 and in the
# Radio News NGrams: the phrases of one to five words -
const _GDELT_SHOW_NGRAM_KINDS = ["1gram", "2gram", "3gram", "4gram", "5gram"];

# GDELT changed the name of the Visual GKG files twice. A file of the articles
# in English is <stamp>.imagetagsv1.csv.gz from the first stamp here up to, and
# not including, the second, and <stamp>.imagetags.csv.gz at any other time. A
# file of the translated articles has "imagetagsv1" in its name from the third
# stamp on. Each stamp was checked against GDELT's server on 2026-12-12.
const _GDELT_VISUAL_GKG_V1_START = "20160212213000";
const _GDELT_VISUAL_GKG_V1_STOP = "20161001200000";
const _GDELT_VISUAL_GKG_TRANSLATED_V1_START = "20160212211500";

"""
    _visual_gkg_name(stamp::String, translated::Bool) -> String

The name of the file of the Visual Global Knowledge Graph for `stamp`, e.g.
`"20220222160000.imagetags.csv.gz"`. Two stamps are compared as text, which
orders them by time, because every stamp is 14 digits.
"""
function _visual_gkg_name(stamp::String, translated::Bool)::String

    # the translated articles -
    if (translated == true)
        if (stamp >= _GDELT_VISUAL_GKG_TRANSLATED_V1_START)
            return stamp * ".translation.imagetagsv1.csv.gz";
        end
        return stamp * ".translation.imagetags.csv.gz";
    end

    # the articles in English -
    if (stamp >= _GDELT_VISUAL_GKG_V1_START && stamp < _GDELT_VISUAL_GKG_V1_STOP)
        return stamp * ".imagetagsv1.csv.gz";
    end

    return stamp * ".imagetags.csv.gz";
end

# === THE CHECKS OF EACH MODEL BELOW HERE =================================== #
# A file of the Global Quotation Graph (GQG) -
function _assert_endpoint(model::MyGdeltQuotationGraphFileEndpointModel)::MyGdeltQuotationGraphFileEndpointModel

    name = "MyGdeltQuotationGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# A file of the Global Embedded Metadata Graph (GEMG) -
function _assert_endpoint(model::MyGdeltEmbeddedMetadataGraphFileEndpointModel)::MyGdeltEmbeddedMetadataGraphFileEndpointModel

    name = "MyGdeltEmbeddedMetadataGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# A file of the Global Relationship Graph (GRG) -
function _assert_endpoint(model::MyGdeltRelationshipGraphFileEndpointModel)::MyGdeltRelationshipGraphFileEndpointModel

    name = "MyGdeltRelationshipGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# A file of the Global Difference Graph (GDG) -
function _assert_endpoint(model::MyGdeltDifferenceGraphFileEndpointModel)::MyGdeltDifferenceGraphFileEndpointModel

    name = "MyGdeltDifferenceGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# A file of the Web News NGrams 3.0 dataset -
function _assert_endpoint(model::MyGdeltWebNGrams3FileEndpointModel)::MyGdeltWebNGrams3FileEndpointModel

    name = "MyGdeltWebNGrams3FileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# A file of the GDELT Article List (GAL) -
function _assert_endpoint(model::MyGdeltArticleListFileEndpointModel)::MyGdeltArticleListFileEndpointModel

    name = "MyGdeltArticleListFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# The list of the latest file of the Global Frontpage Graph (GFG) -
function _assert_endpoint(model::MyGdeltFrontpageGraphLatestFilesEndpointModel)::MyGdeltFrontpageGraphLatestFilesEndpointModel

    return model;
end

# A file of the Global Frontpage Graph (GFG) -
function _assert_endpoint(model::MyGdeltFrontpageGraphFileEndpointModel)::MyGdeltFrontpageGraphFileEndpointModel

    name = "MyGdeltFrontpageGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# The list of the files of the Global Geographic Graph (GGG) -
function _assert_endpoint(model::MyGdeltGeographicGraphFileListEndpointModel)::MyGdeltGeographicGraphFileListEndpointModel

    return model;
end

# A file of the Global Geographic Graph (GGG) -
function _assert_endpoint(model::MyGdeltGeographicGraphFileEndpointModel)::MyGdeltGeographicGraphFileEndpointModel

    name = "MyGdeltGeographicGraphFileEndpointModel";
    _assert_built(model, name);

    # the day of the file, or the month of a file from before April 2020 -
    _assert_day_or_month(model.date, "date", name);

    return model;
end

# The list of the files of the Global Entity Graph (GEG) -
function _assert_endpoint(model::MyGdeltEntityGraphFileListEndpointModel)::MyGdeltEntityGraphFileListEndpointModel

    name = "MyGdeltEntityGraphFileListEndpointModel";
    _assert_built(model, name);

    # the window ends after it starts -
    _assert_time_window(model.start, model.stop, name);

    return model;
end

# A file of the Global Entity Graph (GEG) -
function _assert_endpoint(model::MyGdeltEntityGraphFileEndpointModel)::MyGdeltEntityGraphFileEndpointModel

    name = "MyGdeltEntityGraphFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# The list of the latest files of the Web News NGrams dataset -
function _assert_endpoint(model::MyGdeltWebNGramsLatestFilesEndpointModel)::MyGdeltWebNGramsLatestFilesEndpointModel

    return model;
end

# The list of every file of the Web News NGrams dataset -
function _assert_endpoint(model::MyGdeltWebNGramsFileListEndpointModel)::MyGdeltWebNGramsFileListEndpointModel

    name = "MyGdeltWebNGramsFileListEndpointModel";
    _assert_built(model, name);

    # the window ends after it starts -
    _assert_time_window(model.start, model.stop, name);

    return model;
end

# A file of the Web News NGrams dataset -
function _assert_endpoint(model::MyGdeltWebNGramsFileEndpointModel)::MyGdeltWebNGramsFileEndpointModel

    name = "MyGdeltWebNGramsFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    # the kind of ngram, which is part of the name of a file -
    _assert_one_of(model.kind, _GDELT_WEB_NGRAM_KINDS, "kind", name);

    return model;
end

# A character file of the Web News NGrams dataset -
function _assert_endpoint(model::MyGdeltWebCharGramsFileEndpointModel)::MyGdeltWebCharGramsFileEndpointModel

    name = "MyGdeltWebCharGramsFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# The list of the files of the Television News NGrams dataset for one station -
function _assert_endpoint(model::MyGdeltTelevisionNGramsFileListEndpointModel)::MyGdeltTelevisionNGramsFileListEndpointModel

    name = "MyGdeltTelevisionNGramsFileListEndpointModel";
    _assert_built(model, name);

    # the station: letters and digits, because the station is part of the name of a file -
    _assert_station(model.station, "station", name);

    return model;
end

# A file of the Television News NGrams dataset -
function _assert_endpoint(model::MyGdeltTelevisionNGramsFileEndpointModel)::MyGdeltTelevisionNGramsFileEndpointModel

    name = "MyGdeltTelevisionNGramsFileEndpointModel";
    _assert_built(model, name);

    # the day of the file: 8 digits that name a real day -
    _assert_day(model.date, "date", name);

    # the station: letters and digits, because the station is part of the name of a file -
    _assert_station(model.station, "station", name);

    # the kind of ngram, which is part of the name of a file -
    _assert_one_of(model.kind, _GDELT_TV_NGRAM_KINDS, "kind", name);

    return model;
end

# The list of the files of the Television News NGrams 2.0 dataset for one day -
function _assert_endpoint(model::MyGdeltTelevisionNGrams2FileListEndpointModel)::MyGdeltTelevisionNGrams2FileListEndpointModel

    name = "MyGdeltTelevisionNGrams2FileListEndpointModel";
    _assert_built(model, name);

    # the day of the file: 8 digits that name a real day -
    _assert_day(model.date, "date", name);

    return model;
end

# A file of the Television News NGrams 2.0 dataset -
function _assert_endpoint(model::MyGdeltTelevisionNGrams2FileEndpointModel)::MyGdeltTelevisionNGrams2FileEndpointModel

    name = "MyGdeltTelevisionNGrams2FileEndpointModel";
    _assert_built(model, name);

    # the show: an identifier of the Internet Archive, which is part of the name of a file -
    _assert_show(model.show, "show", name);

    # the kind of ngram, which is part of the name of a file -
    _assert_one_of(model.kind, _GDELT_SHOW_NGRAM_KINDS, "kind", name);

    return model;
end

# The list of the files of the Radio News NGrams dataset for one day -
function _assert_endpoint(model::MyGdeltRadioNGramsFileListEndpointModel)::MyGdeltRadioNGramsFileListEndpointModel

    name = "MyGdeltRadioNGramsFileListEndpointModel";
    _assert_built(model, name);

    # the day of the file: 8 digits that name a real day -
    _assert_day(model.date, "date", name);

    return model;
end

# A file of the Radio News NGrams dataset -
function _assert_endpoint(model::MyGdeltRadioNGramsFileEndpointModel)::MyGdeltRadioNGramsFileEndpointModel

    name = "MyGdeltRadioNGramsFileEndpointModel";
    _assert_built(model, name);

    # the show: an identifier of the Internet Archive, which is part of the name of a file -
    _assert_show(model.show, "show", name);

    # the kind of ngram, which is part of the name of a file -
    _assert_one_of(model.kind, _GDELT_SHOW_NGRAM_KINDS, "kind", name);

    return model;
end

# The list of the latest file of the Visual Global Knowledge Graph (VGKG) -
function _assert_endpoint(model::MyGdeltVisualGkgLatestFilesEndpointModel)::MyGdeltVisualGkgLatestFilesEndpointModel

    return model;
end

# A file of the Visual Global Knowledge Graph (VGKG) -
function _assert_endpoint(model::MyGdeltVisualGkgFileEndpointModel)::MyGdeltVisualGkgFileEndpointModel

    name = "MyGdeltVisualGkgFileEndpointModel";
    _assert_built(model, name);

    # the stamp of the file: 14 digits that name a real time -
    _assert_stamp(model.stamp, "stamp", name);

    return model;
end

# The lookup table of the themes of the Global Knowledge Graph (GKG) -
function _assert_endpoint(model::MyGdeltThemesLookupEndpointModel)::MyGdeltThemesLookupEndpointModel

    return model;
end

# The lookup table of the countries -
function _assert_endpoint(model::MyGdeltCountriesLookupEndpointModel)::MyGdeltCountriesLookupEndpointModel

    return model;
end

# The lookup table of the languages -
function _assert_endpoint(model::MyGdeltLanguagesLookupEndpointModel)::MyGdeltLanguagesLookupEndpointModel

    return model;
end

# The lookup table of the image tags -
function _assert_endpoint(model::MyGdeltImageTagsLookupEndpointModel)::MyGdeltImageTagsLookupEndpointModel

    return model;
end

# The lookup table of the image web tags -
function _assert_endpoint(model::MyGdeltImageWebTagsLookupEndpointModel)::MyGdeltImageWebTagsLookupEndpointModel

    return model;
end

# The codebook of the Global Content Analysis Measures (GCAM) -
function _assert_endpoint(model::MyGdeltGcamCodebookLookupEndpointModel)::MyGdeltGcamCodebookLookupEndpointModel

    return model;
end

# === THE CHECKS OF EACH MODEL ABOVE HERE =================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #

# === THE GRAPHS THAT GDELT WRITES EACH MINUTE BELOW HERE =================== #
"""
    build(model::Type{MyGdeltQuotationGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltQuotationGraphFileEndpointModel

Build the endpoint model for a file of the Global Quotation Graph (GQG) from `data`, and check every value.
This endpoint returns the articles of one minute that hold a quotation.

### Arguments
- `model::Type{MyGdeltQuotationGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltQuotationGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltQuotationGraphFileEndpointModel}, data::NamedTuple)::MyGdeltQuotationGraphFileEndpointModel

    name = "MyGdeltQuotationGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltQuotationGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Quotation Graph (GQG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltQuotationGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/gqg/20261212120100.gqg.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100",));
quotes = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltQuotationGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/gqg/" * model.stamp * ".gqg.json.gz";
end

"""
    build(model::Type{MyGdeltEmbeddedMetadataGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltEmbeddedMetadataGraphFileEndpointModel

Build the endpoint model for a file of the Global Embedded Metadata Graph (GEMG) from `data`, and check every value.
This endpoint returns the metadata in the HTML of the articles of one minute.

### Arguments
- `model::Type{MyGdeltEmbeddedMetadataGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltEmbeddedMetadataGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltEmbeddedMetadataGraphFileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltEmbeddedMetadataGraphFileEndpointModel}, data::NamedTuple)::MyGdeltEmbeddedMetadataGraphFileEndpointModel

    name = "MyGdeltEmbeddedMetadataGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltEmbeddedMetadataGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Embedded Metadata Graph (GEMG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltEmbeddedMetadataGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/gemg/20261212120100.gemg.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltEmbeddedMetadataGraphFileEndpointModel, (stamp = "20261212120100",));
pages = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltEmbeddedMetadataGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/gemg/" * model.stamp * ".gemg.json.gz";
end

"""
    build(model::Type{MyGdeltRelationshipGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltRelationshipGraphFileEndpointModel

Build the endpoint model for a file of the Global Relationship Graph (GRG) from `data`, and check every value.
This endpoint returns the verb phrases in the English articles of one minute.

### Arguments
- `model::Type{MyGdeltRelationshipGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltRelationshipGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltRelationshipGraphFileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltRelationshipGraphFileEndpointModel}, data::NamedTuple)::MyGdeltRelationshipGraphFileEndpointModel

    name = "MyGdeltRelationshipGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltRelationshipGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Relationship Graph (GRG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltRelationshipGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/grg/20261212120100.grg.vcn.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltRelationshipGraphFileEndpointModel, (stamp = "20261212120100",));
phrases = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltRelationshipGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/grg/" * model.stamp * ".grg.vcn.json.gz";
end

"""
    build(model::Type{MyGdeltDifferenceGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltDifferenceGraphFileEndpointModel

Build the endpoint model for a file of the Global Difference Graph (GDG) from `data`, and check every value.
This endpoint returns what changed in the articles that GDELT fetched again in one minute.

### Arguments
- `model::Type{MyGdeltDifferenceGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltDifferenceGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltDifferenceGraphFileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltDifferenceGraphFileEndpointModel}, data::NamedTuple)::MyGdeltDifferenceGraphFileEndpointModel

    name = "MyGdeltDifferenceGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDifferenceGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Difference Graph (GDG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltDifferenceGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/gdg/20261212120100.gdg.v3.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDifferenceGraphFileEndpointModel, (stamp = "20261212120100",));
changes = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDifferenceGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/gdg/" * model.stamp * ".gdg.v3.json.gz";
end

"""
    build(model::Type{MyGdeltWebNGrams3FileEndpointModel}, data::NamedTuple) -> MyGdeltWebNGrams3FileEndpointModel

Build the endpoint model for a file of the Web News NGrams 3.0 dataset from `data`, and check every value.
This endpoint returns each word of the articles of one minute, with the words around it.

### Arguments
- `model::Type{MyGdeltWebNGrams3FileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltWebNGrams3FileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltWebNGrams3FileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltWebNGrams3FileEndpointModel}, data::NamedTuple)::MyGdeltWebNGrams3FileEndpointModel

    name = "MyGdeltWebNGrams3FileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltWebNGrams3FileEndpointModel) -> String

Build the URL string for a file of the Web News NGrams 3.0 dataset.
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltWebNGrams3FileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/webngrams/20261212120100.webngrams.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltWebNGrams3FileEndpointModel, (stamp = "20261212120100",));
words = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltWebNGrams3FileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/webngrams/" * model.stamp * ".webngrams.json.gz";
end

"""
    build(model::Type{MyGdeltArticleListFileEndpointModel}, data::NamedTuple) -> MyGdeltArticleListFileEndpointModel

Build the endpoint model for a file of the GDELT Article List (GAL) from `data`, and check every value.
This endpoint returns the articles that GDELT saw in one minute.

### Arguments
- `model::Type{MyGdeltArticleListFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Returns
- `MyGdeltArticleListFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltArticleListFileEndpointModel, (stamp = "20261212120100",));
```
"""
function build(model::Type{MyGdeltArticleListFileEndpointModel}, data::NamedTuple)::MyGdeltArticleListFileEndpointModel

    name = "MyGdeltArticleListFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltArticleListFileEndpointModel) -> String

Build the URL string for a file of the GDELT Article List (GAL).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltArticleListFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/gal/20261212120100.gal.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltArticleListFileEndpointModel, (stamp = "20261212120100",));
articles = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltArticleListFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/gal/" * model.stamp * ".gal.json.gz";
end

# === THE GRAPHS THAT GDELT WRITES EACH MINUTE ABOVE HERE =================== #

# === THE GLOBAL FRONTPAGE GRAPH BELOW HERE ================================= #
"""
    build(model::Type{MyGdeltFrontpageGraphLatestFilesEndpointModel}, data::NamedTuple) -> MyGdeltFrontpageGraphLatestFilesEndpointModel

Build the endpoint model for the list of the latest file of the Global Frontpage Graph (GFG).
This endpoint returns the newest GFG file, with its size and its MD5 hash.

### Arguments
- `model::Type{MyGdeltFrontpageGraphLatestFilesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltFrontpageGraphLatestFilesEndpointModel)`.

### Returns
- `MyGdeltFrontpageGraphLatestFilesEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltFrontpageGraphLatestFilesEndpointModel);
```
"""
function build(model::Type{MyGdeltFrontpageGraphLatestFilesEndpointModel}, data::NamedTuple)::MyGdeltFrontpageGraphLatestFilesEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltFrontpageGraphLatestFilesEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltFrontpageGraphLatestFilesEndpointModel) -> String

Build the URL string for the list of the latest file of the Global Frontpage Graph (GFG).
An HTTP GET call to this URL returns one line of text, which names the newest file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltFrontpageGraphLatestFilesEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv3/gfg/alpha/lastupdate.txt"`.

### Example
```julia
client = GdeltClient();
files = api(client, build(MyGdeltFrontpageGraphLatestFilesEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltFrontpageGraphLatestFilesEndpointModel)::String

    return client.data_base_url * "/gdeltv3/gfg/alpha/lastupdate.txt";
end

"""
    build(model::Type{MyGdeltFrontpageGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltFrontpageGraphFileEndpointModel

Build the endpoint model for a file of the Global Frontpage Graph (GFG) from `data`, and check every value.
This endpoint returns the links on the front pages of the news sites that GDELT scans in one hour.

### Arguments
- `model::Type{MyGdeltFrontpageGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20250601120000"`.

### Returns
- `MyGdeltFrontpageGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltFrontpageGraphFileEndpointModel, (stamp = "20250601120000",));
```
"""
function build(model::Type{MyGdeltFrontpageGraphFileEndpointModel}, data::NamedTuple)::MyGdeltFrontpageGraphFileEndpointModel

    name = "MyGdeltFrontpageGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltFrontpageGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Frontpage Graph (GFG).
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltFrontpageGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/gfg/alpha/20250601120000.LINKS.TXT.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltFrontpageGraphFileEndpointModel, (stamp = "20250601120000",));
links = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltFrontpageGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/gfg/alpha/" * model.stamp * ".LINKS.TXT.gz";
end

# === THE GLOBAL FRONTPAGE GRAPH ABOVE HERE ================================= #

# === THE GLOBAL GEOGRAPHIC GRAPH AND THE GLOBAL ENTITY GRAPH BELOW HERE ==== #
"""
    build(model::Type{MyGdeltGeographicGraphFileListEndpointModel}, data::NamedTuple) -> MyGdeltGeographicGraphFileListEndpointModel

Build the endpoint model for the list of the files of the Global Geographic Graph (GGG).
This endpoint returns every GGG file.

### Arguments
- `model::Type{MyGdeltGeographicGraphFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltGeographicGraphFileListEndpointModel)`.

### Returns
- `MyGdeltGeographicGraphFileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltGeographicGraphFileListEndpointModel);
```
"""
function build(model::Type{MyGdeltGeographicGraphFileListEndpointModel}, data::NamedTuple)::MyGdeltGeographicGraphFileListEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltGeographicGraphFileListEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltGeographicGraphFileListEndpointModel) -> String

Build the URL string for the list of the files of the Global Geographic Graph (GGG).
An HTTP GET call to this URL returns one line of text for each file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltGeographicGraphFileListEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv3/ggg/MASTERFILELIST.TXT"`.

### Example
```julia
client = GdeltClient();
files = api(client, build(MyGdeltGeographicGraphFileListEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltGeographicGraphFileListEndpointModel)::String

    return client.data_base_url * "/gdeltv3/ggg/MASTERFILELIST.TXT";
end

"""
    build(model::Type{MyGdeltGeographicGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltGeographicGraphFileEndpointModel

Build the endpoint model for a file of the Global Geographic Graph (GGG) from `data`, and check every value.
This endpoint returns the places that the English articles of one day name.

### Arguments
- `model::Type{MyGdeltGeographicGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `date::String` (required): the day of the file, as 8 digits `yyyymmdd`, or the month of a file from before April 2020, as 6 digits `yyyymm`.

### Returns
- `MyGdeltGeographicGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltGeographicGraphFileEndpointModel, (date = "20261201",));
```
"""
function build(model::Type{MyGdeltGeographicGraphFileEndpointModel}, data::NamedTuple)::MyGdeltGeographicGraphFileEndpointModel

    name = "MyGdeltGeographicGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.date = _required_value(data, :date, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltGeographicGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Geographic Graph (GGG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltGeographicGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/ggg/20261201.ggg.v1.english.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltGeographicGraphFileEndpointModel, (date = "20261201",));
places = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltGeographicGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/ggg/" * model.date * ".ggg.v1.english.json.gz";
end

"""
    build(model::Type{MyGdeltEntityGraphFileListEndpointModel}, data::NamedTuple) -> MyGdeltEntityGraphFileListEndpointModel

Build the endpoint model for the list of the files of the Global Entity Graph (GEG) from `data`, and check every value.
This endpoint returns every GEG file.

### Arguments
- `model::Type{MyGdeltEntityGraphFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `start::DateTime` (optional): keep the files whose time is `start` or later, in UTC.
    - `stop::DateTime` (optional): keep the files whose time is `stop` or earlier, in UTC.

  The call `build(MyGdeltEntityGraphFileListEndpointModel)` builds the model with no window, which asks for the whole list of about 95 MB.

### Returns
- `MyGdeltEntityGraphFileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when `stop` is before `start`.

### Example
```julia
using Dates
model = build(MyGdeltEntityGraphFileListEndpointModel, (start = DateTime(2026, 6, 18), stop = DateTime(2026, 6, 19)));
```
"""
function build(model::Type{MyGdeltEntityGraphFileListEndpointModel}, data::NamedTuple)::MyGdeltEntityGraphFileListEndpointModel

    name = "MyGdeltEntityGraphFileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.start = _optional_value(data, :start, DateTime, name);
    endpoint.stop = _optional_value(data, :stop, DateTime, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltEntityGraphFileListEndpointModel) -> String

Build the URL string for the list of the files of the Global Entity Graph (GEG).
An HTTP GET call to this URL returns one line of text for each file.
The `start` and the `stop` of the model are not part of the URL: the [`api`](@ref) method applies the window to the lines that GDELT returns.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltEntityGraphFileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT"`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stop` is before `model.start`.

### Example
```julia
using Dates
client = GdeltClient();
model = build(MyGdeltEntityGraphFileListEndpointModel, (start = DateTime(2026, 6, 18), stop = DateTime(2026, 6, 19)));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltEntityGraphFileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT";
end

"""
    build(model::Type{MyGdeltEntityGraphFileEndpointModel}, data::NamedTuple) -> MyGdeltEntityGraphFileEndpointModel

Build the endpoint model for a file of the Global Entity Graph (GEG) from `data`, and check every value.
This endpoint returns the entities that Google's Cloud Natural Language API found in a sample of the articles.

### Arguments
- `model::Type{MyGdeltEntityGraphFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the time of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20260618222300"`. The `name` column of the GEG file list starts with the stamp of each file.

### Returns
- `MyGdeltEntityGraphFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltEntityGraphFileEndpointModel, (stamp = "20260618222300",));
```
"""
function build(model::Type{MyGdeltEntityGraphFileEndpointModel}, data::NamedTuple)::MyGdeltEntityGraphFileEndpointModel

    name = "MyGdeltEntityGraphFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltEntityGraphFileEndpointModel) -> String

Build the URL string for a file of the Global Entity Graph (GEG).
An HTTP GET call to this URL returns a gzipped file of JSON lines, one line per row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltEntityGraphFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/geg_gcnlapi/20260618222300.geg-gcnlapi.json.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltEntityGraphFileEndpointModel, (stamp = "20260618222300",));
articles = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltEntityGraphFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/geg_gcnlapi/" * model.stamp * ".geg-gcnlapi.json.gz";
end

# === THE GLOBAL GEOGRAPHIC GRAPH AND THE GLOBAL ENTITY GRAPH ABOVE HERE ==== #

# === THE WEB NGRAMS BELOW HERE ============================================= #
"""
    build(model::Type{MyGdeltWebNGramsLatestFilesEndpointModel}, data::NamedTuple) -> MyGdeltWebNGramsLatestFilesEndpointModel

Build the endpoint model for the list of the latest files of the Web News NGrams dataset.
This endpoint returns the three files of the newest quarter hour.

### Arguments
- `model::Type{MyGdeltWebNGramsLatestFilesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltWebNGramsLatestFilesEndpointModel)`.

### Returns
- `MyGdeltWebNGramsLatestFilesEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltWebNGramsLatestFilesEndpointModel);
```
"""
function build(model::Type{MyGdeltWebNGramsLatestFilesEndpointModel}, data::NamedTuple)::MyGdeltWebNGramsLatestFilesEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltWebNGramsLatestFilesEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltWebNGramsLatestFilesEndpointModel) -> String

Build the URL string for the list of the latest files of the Web News NGrams dataset.
An HTTP GET call to this URL returns three lines of text, each the address of a file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltWebNGramsLatestFilesEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv3/web/ngrams/LASTUPDATE.TXT"`.

### Example
```julia
client = GdeltClient();
files = api(client, build(MyGdeltWebNGramsLatestFilesEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltWebNGramsLatestFilesEndpointModel)::String

    return client.data_base_url * "/gdeltv3/web/ngrams/LASTUPDATE.TXT";
end

"""
    build(model::Type{MyGdeltWebNGramsFileListEndpointModel}, data::NamedTuple) -> MyGdeltWebNGramsFileListEndpointModel

Build the endpoint model for the list of every file of the Web News NGrams dataset from `data`, and check every value.
This endpoint returns every Web News NGrams file.

### Arguments
- `model::Type{MyGdeltWebNGramsFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `start::DateTime` (optional): keep the files whose time is `start` or later, in UTC.
    - `stop::DateTime` (optional): keep the files whose time is `stop` or earlier, in UTC.

  The call `build(MyGdeltWebNGramsFileListEndpointModel)` builds the model with no window, which asks for the whole list of about 64 MB.

### Returns
- `MyGdeltWebNGramsFileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, or when `stop` is before `start`.

### Example
```julia
using Dates
model = build(MyGdeltWebNGramsFileListEndpointModel, (start = DateTime(2026, 12, 12), stop = DateTime(2026, 12, 13)));
```
"""
function build(model::Type{MyGdeltWebNGramsFileListEndpointModel}, data::NamedTuple)::MyGdeltWebNGramsFileListEndpointModel

    name = "MyGdeltWebNGramsFileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.start = _optional_value(data, :start, DateTime, name);
    endpoint.stop = _optional_value(data, :stop, DateTime, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltWebNGramsFileListEndpointModel) -> String

Build the URL string for the list of every file of the Web News NGrams dataset.
An HTTP GET call to this URL returns one line of text for each file.
The `start` and the `stop` of the model are not part of the URL: the [`api`](@ref) method applies the window to the lines that GDELT returns.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltWebNGramsFileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv3/web/ngrams/MASTERFILELIST.TXT"`.

### Throws
- `ArgumentError`: when the model was never built, or `model.stop` is before `model.start`.

### Example
```julia
using Dates
client = GdeltClient();
model = build(MyGdeltWebNGramsFileListEndpointModel, (start = DateTime(2026, 12, 12), stop = DateTime(2026, 12, 13)));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltWebNGramsFileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/web/ngrams/MASTERFILELIST.TXT";
end

"""
    build(model::Type{MyGdeltWebNGramsFileEndpointModel}, data::NamedTuple) -> MyGdeltWebNGramsFileEndpointModel

Build the endpoint model for a file of the Web News NGrams dataset from `data`, and check every value.
This endpoint returns how often each word, or each two-word phrase, appears in the articles of one quarter hour.

### Arguments
- `model::Type{MyGdeltWebNGramsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `stamp::String` (required): the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212144500"`.
    - `kind::String` (required): `"1gram"` for the words, or `"2gram"` for the two-word phrases.

### Returns
- `MyGdeltWebNGramsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "1gram"));
```
"""
function build(model::Type{MyGdeltWebNGramsFileEndpointModel}, data::NamedTuple)::MyGdeltWebNGramsFileEndpointModel

    name = "MyGdeltWebNGramsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);
    endpoint.kind = _required_value(data, :kind, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltWebNGramsFileEndpointModel) -> String

Build the URL string for a file of the Web News NGrams dataset.
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltWebNGramsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/web/ngrams/20261212144500.1gram.txt.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "1gram"));
words = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltWebNGramsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/web/ngrams/" * model.stamp * "." * model.kind * ".txt.gz";
end

"""
    build(model::Type{MyGdeltWebCharGramsFileEndpointModel}, data::NamedTuple) -> MyGdeltWebCharGramsFileEndpointModel

Build the endpoint model for a character file of the Web News NGrams dataset from `data`, and check every value.
This endpoint returns how often each sequence of 1 to 5 characters appears in the articles of one quarter hour.

### Arguments
- `model::Type{MyGdeltWebCharGramsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `stamp::String` (required): the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212144500"`.

### Returns
- `MyGdeltWebCharGramsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltWebCharGramsFileEndpointModel, (stamp = "20261212144500",));
```
"""
function build(model::Type{MyGdeltWebCharGramsFileEndpointModel}, data::NamedTuple)::MyGdeltWebCharGramsFileEndpointModel

    name = "MyGdeltWebCharGramsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.stamp = _required_value(data, :stamp, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltWebCharGramsFileEndpointModel) -> String

Build the URL string for a character file of the Web News NGrams dataset.
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltWebCharGramsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/web/ngrams/20261212144500.chargram.txt.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltWebCharGramsFileEndpointModel, (stamp = "20261212144500",));
characters = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltWebCharGramsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/web/ngrams/" * model.stamp * ".chargram.txt.gz";
end

# === THE WEB NGRAMS ABOVE HERE ============================================= #

# === THE NGRAMS OF TELEVISION AND RADIO NEWS BELOW HERE ==================== #
"""
    build(model::Type{MyGdeltTelevisionNGramsFileListEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionNGramsFileListEndpointModel

Build the endpoint model for the list of the files of the Television News NGrams dataset for one station from `data`, and check every value.
This endpoint returns every Television News NGrams file of one station.

### Arguments
- `model::Type{MyGdeltTelevisionNGramsFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `station::String` (required): the identifier of the station, e.g. `"CNN"`. An identifier is letters and digits.

### Returns
- `MyGdeltTelevisionNGramsFileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltTelevisionNGramsFileListEndpointModel, (station = "CNN",));
```
"""
function build(model::Type{MyGdeltTelevisionNGramsFileListEndpointModel}, data::NamedTuple)::MyGdeltTelevisionNGramsFileListEndpointModel

    name = "MyGdeltTelevisionNGramsFileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.station = _required_value(data, :station, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionNGramsFileListEndpointModel) -> String

Build the URL string for the list of the files of the Television News NGrams dataset for one station.
An HTTP GET call to this URL returns one line of text for each file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltTelevisionNGramsFileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iatv/ngrams/FILELIST-CNN.TXT"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionNGramsFileListEndpointModel, (station = "CNN",));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionNGramsFileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iatv/ngrams/FILELIST-" * model.station * ".TXT";
end

"""
    build(model::Type{MyGdeltTelevisionNGramsFileEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionNGramsFileEndpointModel

Build the endpoint model for a file of the Television News NGrams dataset from `data`, and check every value.
This endpoint returns how often each word, or each two-word phrase, appears in the closed captions of one station on one day.

### Arguments
- `model::Type{MyGdeltTelevisionNGramsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `date::String` (required): the day of the file, as 8 digits `yyyymmdd`.
    - `station::String` (required): the identifier of the station, e.g. `"CNN"`. An identifier is letters and digits.
    - `kind::String` (required): `"1gram"` for the words, or `"2gram"` for the two-word phrases.

### Returns
- `MyGdeltTelevisionNGramsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN", kind = "1gram"));
```
"""
function build(model::Type{MyGdeltTelevisionNGramsFileEndpointModel}, data::NamedTuple)::MyGdeltTelevisionNGramsFileEndpointModel

    name = "MyGdeltTelevisionNGramsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.date = _required_value(data, :date, String, name);
    endpoint.station = _required_value(data, :station, String, name);
    endpoint.kind = _required_value(data, :kind, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionNGramsFileEndpointModel) -> String

Build the URL string for a file of the Television News NGrams dataset.
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltTelevisionNGramsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iatv/ngrams/20241010.CNN.1gram.txt.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN", kind = "1gram"));
words = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionNGramsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iatv/ngrams/" * model.date * "." * model.station * "." * model.kind * ".txt.gz";
end

"""
    build(model::Type{MyGdeltTelevisionNGrams2FileListEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionNGrams2FileListEndpointModel

Build the endpoint model for the list of the files of the Television News NGrams 2.0 dataset for one day from `data`, and check every value.
This endpoint returns the Television News NGrams 2.0 files of the shows that started on one day.

### Arguments
- `model::Type{MyGdeltTelevisionNGrams2FileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `date::String` (required): the day of the list, as 8 digits `yyyymmdd`.

### Returns
- `MyGdeltTelevisionNGrams2FileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltTelevisionNGrams2FileListEndpointModel, (date = "20200601",));
```
"""
function build(model::Type{MyGdeltTelevisionNGrams2FileListEndpointModel}, data::NamedTuple)::MyGdeltTelevisionNGrams2FileListEndpointModel

    name = "MyGdeltTelevisionNGrams2FileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.date = _required_value(data, :date, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionNGrams2FileListEndpointModel) -> String

Build the URL string for the list of the files of the Television News NGrams 2.0 dataset for one day.
An HTTP GET call to this URL returns one line of text for each file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltTelevisionNGrams2FileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iatv/ngramsv2/20200601.txt"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionNGrams2FileListEndpointModel, (date = "20200601",));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionNGrams2FileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iatv/ngramsv2/" * model.date * ".txt";
end

"""
    build(model::Type{MyGdeltTelevisionNGrams2FileEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionNGrams2FileEndpointModel

Build the endpoint model for a file of the Television News NGrams 2.0 dataset from `data`, and check every value.
This endpoint returns how often each phrase appears in the closed captions of one show.

### Arguments
- `model::Type{MyGdeltTelevisionNGrams2FileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `show::String` (required): the identifier of the show in the Internet Archive, e.g. `"ALJAZ_20200601_000000_NEWS_LIVE_-_30"`.
    - `kind::String` (required): `"1gram"`, `"2gram"`, `"3gram"`, `"4gram"`, or `"5gram"`, the number of words in a phrase.

### Returns
- `MyGdeltTelevisionNGrams2FileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "1gram"));
```
"""
function build(model::Type{MyGdeltTelevisionNGrams2FileEndpointModel}, data::NamedTuple)::MyGdeltTelevisionNGrams2FileEndpointModel

    name = "MyGdeltTelevisionNGrams2FileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.show = _required_value(data, :show, String, name);
    endpoint.kind = _required_value(data, :kind, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionNGrams2FileEndpointModel) -> String

Build the URL string for a file of the Television News NGrams 2.0 dataset.
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltTelevisionNGrams2FileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iatv/ngramsv2/ALJAZ_20200601_000000_NEWS_LIVE_-_30.1gram.v2.txt.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "1gram"));
phrases = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionNGrams2FileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iatv/ngramsv2/" * model.show * "." * model.kind * ".v2.txt.gz";
end

"""
    build(model::Type{MyGdeltRadioNGramsFileListEndpointModel}, data::NamedTuple) -> MyGdeltRadioNGramsFileListEndpointModel

Build the endpoint model for the list of the files of the Radio News NGrams dataset for one day from `data`, and check every value.
This endpoint returns the Radio News NGrams files of the shows that started on one day.

### Arguments
- `model::Type{MyGdeltRadioNGramsFileListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the key:
    - `date::String` (required): the day of the list, as 8 digits `yyyymmdd`.

### Returns
- `MyGdeltRadioNGramsFileListEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltRadioNGramsFileListEndpointModel, (date = "20200601",));
```
"""
function build(model::Type{MyGdeltRadioNGramsFileListEndpointModel}, data::NamedTuple)::MyGdeltRadioNGramsFileListEndpointModel

    name = "MyGdeltRadioNGramsFileListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its field from the data -
    endpoint = model();
    endpoint.date = _required_value(data, :date, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltRadioNGramsFileListEndpointModel) -> String

Build the URL string for the list of the files of the Radio News NGrams dataset for one day.
An HTTP GET call to this URL returns one line of text for each file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltRadioNGramsFileListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iaradio/ngrams/20200601.txt"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltRadioNGramsFileListEndpointModel, (date = "20200601",));
files = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltRadioNGramsFileListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iaradio/ngrams/" * model.date * ".txt";
end

"""
    build(model::Type{MyGdeltRadioNGramsFileEndpointModel}, data::NamedTuple) -> MyGdeltRadioNGramsFileEndpointModel

Build the endpoint model for a file of the Radio News NGrams dataset from `data`, and check every value.
This endpoint returns how often each phrase appears in the machine transcript of one radio show.

### Arguments
- `model::Type{MyGdeltRadioNGramsFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `show::String` (required): the identifier of the show in the Internet Archive, e.g. `"BBC_World_Service_20200601_000000"`.
    - `kind::String` (required): `"1gram"`, `"2gram"`, `"3gram"`, `"4gram"`, or `"5gram"`, the number of words in a phrase.

### Returns
- `MyGdeltRadioNGramsFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltRadioNGramsFileEndpointModel, (show = "BBC_World_Service_20200601_000000", kind = "1gram"));
```
"""
function build(model::Type{MyGdeltRadioNGramsFileEndpointModel}, data::NamedTuple)::MyGdeltRadioNGramsFileEndpointModel

    name = "MyGdeltRadioNGramsFileEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.show = _required_value(data, :show, String, name);
    endpoint.kind = _required_value(data, :kind, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltRadioNGramsFileEndpointModel) -> String

Build the URL string for a file of the Radio News NGrams dataset.
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltRadioNGramsFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv3/iaradio/ngrams/BBC_World_Service_20200601_000000.1gram.txt.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltRadioNGramsFileEndpointModel, (show = "BBC_World_Service_20200601_000000", kind = "1gram"));
phrases = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltRadioNGramsFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv3/iaradio/ngrams/" * model.show * "." * model.kind * ".txt.gz";
end

# === THE NGRAMS OF TELEVISION AND RADIO NEWS ABOVE HERE ==================== #

# === THE VISUAL GLOBAL KNOWLEDGE GRAPH BELOW HERE ========================== #
"""
    build(model::Type{MyGdeltVisualGkgLatestFilesEndpointModel}, data::NamedTuple) -> MyGdeltVisualGkgLatestFilesEndpointModel

Build the endpoint model for the list of the latest file of the Visual Global Knowledge Graph (VGKG).
This endpoint returns the newest VGKG file, with its size and its MD5 hash.

### Arguments
- `model::Type{MyGdeltVisualGkgLatestFilesEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltVisualGkgLatestFilesEndpointModel)`.

### Returns
- `MyGdeltVisualGkgLatestFilesEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltVisualGkgLatestFilesEndpointModel);
```
"""
function build(model::Type{MyGdeltVisualGkgLatestFilesEndpointModel}, data::NamedTuple)::MyGdeltVisualGkgLatestFilesEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltVisualGkgLatestFilesEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltVisualGkgLatestFilesEndpointModel) -> String

Build the URL string for the list of the latest file of the Visual Global Knowledge Graph (VGKG).
An HTTP GET call to this URL returns one line of text, which names the newest file.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltVisualGkgLatestFilesEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/gdeltv2_cloudvision/lastupdate.txt"`.

### Example
```julia
client = GdeltClient();
files = api(client, build(MyGdeltVisualGkgLatestFilesEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltVisualGkgLatestFilesEndpointModel)::String

    return client.data_base_url * "/gdeltv2_cloudvision/lastupdate.txt";
end

"""
    build(model::Type{MyGdeltVisualGkgFileEndpointModel}, data::NamedTuple) -> MyGdeltVisualGkgFileEndpointModel

Build the endpoint model for a file of the Visual Global Knowledge Graph (VGKG) from `data`, and check every value.
This endpoint returns what Google's Cloud Vision API found in the images of the articles of one quarter hour.

### Arguments
- `model::Type{MyGdeltVisualGkgFileEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `stamp::String` (required): the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20220222160000"`.
    - `translated::Bool` (optional): `true` for the images of the translated articles, which GDELT published until 2016-10-01. The default is `false`.

### Returns
- `MyGdeltVisualGkgFileEndpointModel`: the model, ready to pass to [`api`](@ref) or to [`download`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a required key is missing, when a value is of the wrong type, or when a value is not of the form given under Arguments.

### Example
```julia
model = build(MyGdeltVisualGkgFileEndpointModel, (stamp = "20220222160000",));
```
"""
function build(model::Type{MyGdeltVisualGkgFileEndpointModel}, data::NamedTuple)::MyGdeltVisualGkgFileEndpointModel

    name = "MyGdeltVisualGkgFileEndpointModel";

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
    url(client::GdeltClient, model::MyGdeltVisualGkgFileEndpointModel) -> String

Build the URL string for a file of the Visual Global Knowledge Graph (VGKG).
An HTTP GET call to this URL returns a gzipped tab-delimited file with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltVisualGkgFileEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g. `"https://data.gdeltproject.org/gdeltv2_cloudvision/20220222160000.imagetags.csv.gz"`.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltVisualGkgFileEndpointModel, (stamp = "20220222160000",));
images = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltVisualGkgFileEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    return client.data_base_url * "/gdeltv2_cloudvision/" * _visual_gkg_name(model.stamp, model.translated);
end

# === THE VISUAL GLOBAL KNOWLEDGE GRAPH ABOVE HERE ========================== #

# === THE LOOKUP TABLES BELOW HERE ========================================== #
"""
    build(model::Type{MyGdeltThemesLookupEndpointModel}, data::NamedTuple) -> MyGdeltThemesLookupEndpointModel

Build the endpoint model for the lookup table of the themes of the Global Knowledge Graph (GKG).
This endpoint returns the GKG themes, one row per theme.

### Arguments
- `model::Type{MyGdeltThemesLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltThemesLookupEndpointModel)`.

### Returns
- `MyGdeltThemesLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltThemesLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltThemesLookupEndpointModel}, data::NamedTuple)::MyGdeltThemesLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltThemesLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltThemesLookupEndpointModel) -> String

Build the URL string for the lookup table of the themes of the Global Knowledge Graph (GKG).
An HTTP GET call to this URL returns a tab-delimited table with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltThemesLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/api/v2/guides/LOOKUP-GKGTHEMES.TXT"`.

### Example
```julia
client = GdeltClient();
themes = api(client, build(MyGdeltThemesLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltThemesLookupEndpointModel)::String

    return client.data_base_url * "/api/v2/guides/LOOKUP-GKGTHEMES.TXT";
end

"""
    build(model::Type{MyGdeltCountriesLookupEndpointModel}, data::NamedTuple) -> MyGdeltCountriesLookupEndpointModel

Build the endpoint model for the lookup table of the countries.
This endpoint returns the countries that the query APIs know, one row per country.

### Arguments
- `model::Type{MyGdeltCountriesLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltCountriesLookupEndpointModel)`.

### Returns
- `MyGdeltCountriesLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltCountriesLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltCountriesLookupEndpointModel}, data::NamedTuple)::MyGdeltCountriesLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltCountriesLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltCountriesLookupEndpointModel) -> String

Build the URL string for the lookup table of the countries.
An HTTP GET call to this URL returns a tab-delimited table with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltCountriesLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/api/v2/guides/LOOKUP-COUNTRIES.TXT"`.

### Example
```julia
client = GdeltClient();
countries = api(client, build(MyGdeltCountriesLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltCountriesLookupEndpointModel)::String

    return client.data_base_url * "/api/v2/guides/LOOKUP-COUNTRIES.TXT";
end

"""
    build(model::Type{MyGdeltLanguagesLookupEndpointModel}, data::NamedTuple) -> MyGdeltLanguagesLookupEndpointModel

Build the endpoint model for the lookup table of the languages.
This endpoint returns the languages that the query APIs know, one row per language.

### Arguments
- `model::Type{MyGdeltLanguagesLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltLanguagesLookupEndpointModel)`.

### Returns
- `MyGdeltLanguagesLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltLanguagesLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltLanguagesLookupEndpointModel}, data::NamedTuple)::MyGdeltLanguagesLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltLanguagesLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltLanguagesLookupEndpointModel) -> String

Build the URL string for the lookup table of the languages.
An HTTP GET call to this URL returns a tab-delimited table with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltLanguagesLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/api/v2/guides/LOOKUP-LANGUAGES.TXT"`.

### Example
```julia
client = GdeltClient();
languages = api(client, build(MyGdeltLanguagesLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltLanguagesLookupEndpointModel)::String

    return client.data_base_url * "/api/v2/guides/LOOKUP-LANGUAGES.TXT";
end

"""
    build(model::Type{MyGdeltImageTagsLookupEndpointModel}, data::NamedTuple) -> MyGdeltImageTagsLookupEndpointModel

Build the endpoint model for the lookup table of the image tags.
This endpoint returns the tags of the images of the articles, one row per tag.

### Arguments
- `model::Type{MyGdeltImageTagsLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltImageTagsLookupEndpointModel)`.

### Returns
- `MyGdeltImageTagsLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltImageTagsLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltImageTagsLookupEndpointModel}, data::NamedTuple)::MyGdeltImageTagsLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltImageTagsLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltImageTagsLookupEndpointModel) -> String

Build the URL string for the lookup table of the image tags.
An HTTP GET call to this URL returns a tab-delimited table with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltImageTagsLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/api/v2/guides/LOOKUP-IMAGETAGS.TXT"`.

### Example
```julia
client = GdeltClient();
tags = api(client, build(MyGdeltImageTagsLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltImageTagsLookupEndpointModel)::String

    return client.data_base_url * "/api/v2/guides/LOOKUP-IMAGETAGS.TXT";
end

"""
    build(model::Type{MyGdeltImageWebTagsLookupEndpointModel}, data::NamedTuple) -> MyGdeltImageWebTagsLookupEndpointModel

Build the endpoint model for the lookup table of the image web tags.
This endpoint returns the web tags of the images of the articles, one row per tag.

### Arguments
- `model::Type{MyGdeltImageWebTagsLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltImageWebTagsLookupEndpointModel)`.

### Returns
- `MyGdeltImageWebTagsLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltImageWebTagsLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltImageWebTagsLookupEndpointModel}, data::NamedTuple)::MyGdeltImageWebTagsLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltImageWebTagsLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltImageWebTagsLookupEndpointModel) -> String

Build the URL string for the lookup table of the image web tags.
An HTTP GET call to this URL returns a tab-delimited table with no header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltImageWebTagsLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT"`.

### Example
```julia
client = GdeltClient();
tags = api(client, build(MyGdeltImageWebTagsLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltImageWebTagsLookupEndpointModel)::String

    return client.data_base_url * "/api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT";
end

"""
    build(model::Type{MyGdeltGcamCodebookLookupEndpointModel}, data::NamedTuple) -> MyGdeltGcamCodebookLookupEndpointModel

Build the endpoint model for the codebook of the Global Content Analysis Measures (GCAM).
This endpoint returns the dimensions that GCAM measures in each article, one row per dimension.

### Arguments
- `model::Type{MyGdeltGcamCodebookLookupEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltGcamCodebookLookupEndpointModel)`.

### Returns
- `MyGdeltGcamCodebookLookupEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltGcamCodebookLookupEndpointModel);
```
"""
function build(model::Type{MyGdeltGcamCodebookLookupEndpointModel}, data::NamedTuple)::MyGdeltGcamCodebookLookupEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltGcamCodebookLookupEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltGcamCodebookLookupEndpointModel) -> String

Build the URL string for the codebook of the Global Content Analysis Measures (GCAM).
An HTTP GET call to this URL returns a tab-delimited table that starts with a header row.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files.
- `model::MyGdeltGcamCodebookLookupEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://data.gdeltproject.org/documentation/GCAM-MASTER-CODEBOOK.TXT"`.

### Example
```julia
client = GdeltClient();
codebook = api(client, build(MyGdeltGcamCodebookLookupEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltGcamCodebookLookupEndpointModel)::String

    return client.data_base_url * "/documentation/GCAM-MASTER-CODEBOOK.TXT";
end

# === THE LOOKUP TABLES ABOVE HERE ========================================== #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
