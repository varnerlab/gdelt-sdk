# =============================================================================
# GdeltSDK | the models of the query APIs
# =============================================================================
# One model for each mode of each GDELT query API. A mode is one endpoint,
# because each mode returns a different table.
#
# Every model of the DOC 2.0 API holds the search query and the search window.
# The window is named in one of two ways: a timespan that counts back from now,
# e.g. "1d", or a startdatetime and an enddatetime, each a time stamp of 14
# digits in UTC. With neither, DOC 2.0 searches the last 3 months.
#
# DOC 2.0 has two more modes, ArtGallery and ImageGallery, which have no model
# here. GDELT answers those two modes with a web page only ("Article Gallery
# and Image Gallery modes only support HTML output format", 2026-12-12). The
# ArtList mode returns the articles of ArtGallery as a table, and the
# ImageCollageInfo mode returns the images of ImageGallery.
# =============================================================================

# === DOC 2.0 BELOW HERE ===================================================== #
"""
    mutable struct MyGdeltDocArticleListEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `ArtList` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the list of the news articles that match a query, one row per article.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`. The query takes keywords, quoted phrases, `OR` inside parentheses, and the operators of the DOC 2.0 API.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of articles to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the articles: `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocArticleListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocArticleListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocArticleListEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltDocArticleListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocImageCollageEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `ImageCollage` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the images of the articles that match a query, for the images that the GDELT Visual Global Knowledge Graph (VGKG) processed, one row per image.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocImageCollageEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocImageCollageEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocImageCollageEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltDocImageCollageEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocImageCollageInfoEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `ImageCollageInfo` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the images of the `ImageCollage` mode, and for each image how often the image was seen on the web and the web pages that showed the image.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocImageCollageInfoEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocImageCollageInfoEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocImageCollageInfoEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltDocImageCollageInfoEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocImageCollageShareEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `ImageCollageShare` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the images that the articles that match a query name for social media, one row per image, with the address of the article.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocImageCollageShareEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocImageCollageShareEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocImageCollageShareEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltDocImageCollageShareEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineVolumeEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineVol` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the volume of the news coverage that matches a query over time, as a percent of all the coverage that GDELT monitored in each time step.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineVolumeEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineVolumeEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineVolumeEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineVolumeEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineVolumeRawEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineVolRaw` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the number of articles that match a query in each time step, with the number of all the articles that GDELT monitored in that time step.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineVolumeRawEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineVolumeRawEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineVolumeRawEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineVolumeRawEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineVolumeInfoEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineVolInfo` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the volume timeline of the `TimelineVol` mode, with the most relevant articles of each time step.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineVolumeInfoEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineVolumeInfoEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineVolumeInfoEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineVolumeInfoEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineToneEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineTone` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the average tone of the news coverage that matches a query over time.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineToneEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineToneEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineToneEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineToneEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineLanguageEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineLang` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each language of the coverage.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineLanguageEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineLanguageEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineLanguageEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineLanguageEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocTimelineSourceCountryEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `TimelineSourceCountry` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each country of the outlets.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocTimelineSourceCountryEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocTimelineSourceCountryEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocTimelineSourceCountryEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}

    # methods -
    MyGdeltDocTimelineSourceCountryEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocToneChartEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `ToneChart` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns a histogram of the tone of the articles that match a query: the number of articles in each tone bin, with the top articles of each bin.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocToneChartEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocToneChartEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocToneChartEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}

    # methods -
    MyGdeltDocToneChartEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocWordCloudImageTagsEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `WordCloudImageTags` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the tags that the GDELT Visual Global Knowledge Graph (VGKG) gave most often to the images of the articles that match a query.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocWordCloudImageTagsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocWordCloudImageTagsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocWordCloudImageTagsEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}

    # methods -
    MyGdeltDocWordCloudImageTagsEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDocWordCloudImageWebTagsEndpointModel <: AbstractGdeltDocEndpointModel

Endpoint model for the `WordCloudImageWebTags` mode of the GDELT DOC 2.0 API, `GET /api/v2/doc/doc`.
This endpoint returns the tags that web pages gave most often to the images of the articles that match a query.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `min`, `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, or `months`, e.g. `"1d"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltDocWordCloudImageWebTagsEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDocWordCloudImageWebTagsEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDocWordCloudImageWebTagsEndpointModel <: AbstractGdeltDocEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}

    # methods -
    MyGdeltDocWordCloudImageWebTagsEndpointModel() = new(); # empty, the build method sets the fields
end

# === DOC 2.0 ABOVE HERE ===================================================== #
