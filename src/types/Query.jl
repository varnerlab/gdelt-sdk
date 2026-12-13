# =============================================================================
# GdeltSDK | the models of the query APIs
# =============================================================================
# One model for each mode of each GDELT query API. A mode is one endpoint,
# because each mode returns a different table.
#
# Every model of the DOC 2.0 API holds the search query and the search window.
# The window is named in one of two ways: a timespan that counts back from now,
# e.g. "1d", or a startdatetime and an enddatetime, each a time stamp of 14
# digits in UTC. GDELT documents explicit windows starting in January 2017.
# Non-timeline modes use the final three months of the requested window.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, or `"toneasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, or `"toneasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of images to return, between `1` and `250`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the images: `"datedesc"`, `"dateasc"`, `"tonedesc"`, or `"toneasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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

The query for the week ending 2026-12-12 returned no tags. The newest file in
the Visual Global Knowledge Graph inventory is dated 2022-02-22.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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

The query for the week ending 2026-12-12 returned no tags. The newest file in
the Visual Global Knowledge Graph inventory is dated 2022-02-22.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"\\"federal reserve\\""`, or `"inflation sourcecountry:US"`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"`, `"24H"`, `"1d"`, `"1week"`, or `"3months"`. Optional; `nothing` leaves it out of the request.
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

# The Context 2.0 API searches the sentences of the articles that GDELT
# monitored in the last 72 hours. The API has one mode, ArtList.
# Documentation: https://blog.gdeltproject.org/announcing-the-gdelt-context-2-0-api/

# === CONTEXT 2.0 BELOW HERE ================================================= #
"""
    mutable struct MyGdeltContextArticleListEndpointModel <: AbstractGdeltContextEndpointModel

Endpoint model for the `ArtList` mode of the GDELT Context 2.0 API, `GET /api/v2/context/context`.
This endpoint returns the news articles that hold a sentence that matches a query, one row per article, with one matching sentence of the article and the text around that sentence. GDELT returns at most one sentence per article. A query of the DOC 2.0 API matches an article when the words of the query appear anywhere in the article. A query of the Context 2.0 API matches a sentence when the words of the query appear together in the sentence. The Context 2.0 API searches the articles of the last 72 hours.

### Fields
- `query::String`: the search query, e.g. `"inflation"`, `"inflation domain:reuters.com"`, or `"(inflation OR prices)"`. The query takes keywords, quoted phrases, `OR` inside parentheses, a minus sign that excludes a term, and the operators `domain:`, `domainis:`, `near<n>:`, and `repeat<n>:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a positive duration of at least 15 minutes, e.g. `"15min"` or `"24H"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of sentences to return, between `1` and `200`. GDELT returns `75` when it is left out. Optional; `nothing` leaves it out of the request.
- `isquote::Union{Nothing,Bool}`: The value `true` returns only the sentences that hold a quotation mark. The request then carries `isquote=1`. Optional; `nothing` and `false` leave it out of the request.
- `searchlang::Union{Nothing,String}`: the language to search in, as a language code from the list of supported languages in GDELT's documentation of the Context 2.0 API. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the sentences: `"datedesc"` or `"dateasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltContextArticleListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltContextArticleListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltContextArticleListEndpointModel <: AbstractGdeltContextEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    maxrecords::Union{Nothing,Int64}
    isquote::Union{Nothing,Bool}
    searchlang::Union{Nothing,String}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltContextArticleListEndpointModel() = new(); # empty, the build method sets the fields
end

# === CONTEXT 2.0 ABOVE HERE ================================================= #

# The TV 2.0 API searches the closed captions of the television news in the
# Internet Archive's Television News Archive, in clips of 15 seconds. Every
# mode but StationDetails and TrendingTopics takes a search query.
#
# The archive ends on 2024-10-10: that day is the newest EndDate in the answer
# of the StationDetails mode on 2026-12-12. A search window after that day
# holds no broadcast, so name a window with a startdatetime and an enddatetime
# before that day.
# Documentation: https://blog.gdeltproject.org/gdelt-2-0-television-api-debuts/

# === TV 2.0 BELOW HERE ====================================================== #
"""
    mutable struct MyGdeltTelevisionClipGalleryEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `ClipGallery` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the clips that match a query best, one row per clip, with the show, the station, the time the clip aired, the text of the clip, and the address of the clip at the Internet Archive. A clip is 15 seconds of a broadcast.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the UTC offset for the search window and clip times, e.g. `"-05:00"`. The default is UTC.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of clips to return, between `1` and `3000`. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the clips: `"datedesc"` or `"dateasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionClipGalleryEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionClipGalleryEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionClipGalleryEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionClipGalleryEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionShowChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `ShowChart` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the share of each television show in the clips that match a query, in percent, for the shows with the most matching clips.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the unit of the values: `"perc"` for the percent of the monitored airtime of a station, or `"raw"` for the number of matching clips. GDELT returns percents when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionShowChartEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionShowChartEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionShowChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionShowChartEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionStationChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `StationChart` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns how much of the airtime of each station of a query matches the query over the search window.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the unit of the values: `"perc"` for the percent of the monitored airtime of a station, or `"raw"` for the number of matching clips. GDELT returns percents when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionStationChartEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionStationChartEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionStationChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionStationChartEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionStationDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `StationDetails` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the television stations that the TV 2.0 API searches, one row per station, with the first and the last day of the broadcasts that the archive holds of the station.

### Fields
The model has no fields.

### Constructors
- `MyGdeltTelevisionStationDetailsEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltTelevisionStationDetailsEndpointModel)` returns the same.
"""
mutable struct MyGdeltTelevisionStationDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # methods -
    MyGdeltTelevisionStationDetailsEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltTelevisionTimelineVolumeEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVol` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns how much of the airtime of each station of a query matches the query over time.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the unit of the values: `"perc"` for the percent of the monitored airtime of a station, or `"raw"` for the number of matching clips. GDELT returns percents when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, from `0` (unsmoothed) to `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionTimelineVolumeEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionTimelineVolumeEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionTimelineVolumeEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionTimelineVolumeEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolHeatmap` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the airtime that matches a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the unit of the values: `"perc"` for the percent of the monitored airtime of a station, or `"raw"` for the number of matching clips. GDELT returns percents when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, from `0` (unsmoothed) to `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionTimelineVolumeStreamEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolStream` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the timeline of the `TimelineVol` mode. GDELT's web page draws this mode as a streamgraph, and the JSON holds the same series as the `TimelineVol` mode.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the unit of the values: `"perc"` for the percent of the monitored airtime of a station, or `"raw"` for the number of matching clips. GDELT returns percents when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, from `0` (unsmoothed) to `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionTimelineVolumeStreamEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionTimelineVolumeStreamEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionTimelineVolumeStreamEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionTimelineVolumeStreamEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolNorm` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the number of clips that the archive holds of each station of a query in each time step. A clip is 15 seconds of a broadcast. The percents of the `TimelineVol` mode are percents of this number.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `datanorm::Union{Nothing,String}`: the normalization setting sent to GDELT. With the default setting this mode counts monitored 15-second clips per station and time step.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, from `0` (unsmoothed) to `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    datanorm::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionTrendingTopicsEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TrendingTopics` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the topics and the phrases that are trending on television news, overall and for each national station.

### Fields
The model has no fields.

### Constructors
- `MyGdeltTelevisionTrendingTopicsEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltTelevisionTrendingTopicsEndpointModel)` returns the same.
"""
mutable struct MyGdeltTelevisionTrendingTopicsEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # methods -
    MyGdeltTelevisionTrendingTopicsEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltTelevisionWordCloudEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloud` mode of the GDELT TV 2.0 API, `GET /api/v2/tv/tv`.
This endpoint returns the words that the clips that match a query best say most often.

### Fields
- `query::String`: the search query, e.g. `"inflation"` or `"inflation station:CNN"`. The query searches the closed captions of the broadcasts, and takes keywords, quoted phrases, `OR` inside parentheses, and the operators `station:`, `show:`, and `context:`.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. On 2026-12-12 the newest broadcast of the archive that the TV 2.0 API searches was of 2024-10-10, so a timespan that started after that day found no broadcast. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The oldest broadcast of the archive is of 2009-06-04. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionWordCloudEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionWordCloudEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionWordCloudEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionWordCloudEndpointModel() = new(); # empty, the build method sets the fields
end

# === TV 2.0 ABOVE HERE ====================================================== #

# The TV AI API searches, second by second, what Google's Cloud Video API and
# Cloud Natural Language API read in the broadcasts of a few stations: the
# machine transcript, the closed captions, the entities of the closed
# captions, the text on the screen, and the labels of the picture.
#
# The modes that the documentation lists, 15 in all, one model each:
#   CapNlpEntityDetails, ClipGallery, ShowChart, StationChart, StationDetails,
#   TimelineVol, TimelineVolHeatmap, TimelineVolStream, TimelineVolNorm,
#   VisualEntityDetails, WordCloudAsr, WordCloudCap, WordCloudCapNLP,
#   WordCloudOCR, WordCloudVisual
#
# The operators of a TV AI query:
#   asr:"words"          the machine transcript
#   cap:"words"          the closed captions
#   capnlp:"identifier"  an entity of the closed captions; the identifiers are
#                        the answer of the CapNlpEntityDetails mode
#   ocr:"words"          the text on the screen, up to five words
#   visual:"label"       a label of the picture; the labels are the answer of
#                        the VisualEntityDetails mode
#   station:CNN          one station; the stations are the answer of the
#                        StationDetails mode
#   show:"name"          one show, by its full name
#   dow:0                one day of the week, where 0 is Sunday
#   (a OR b)             either of two terms
#   -cap:"words"         a minus sign excludes a term
# Documentation: https://blog.gdeltproject.org/television-2-0-ai-api-debuts/

# === TV AI BELOW HERE ======================================================= #
"""
    mutable struct MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `CapNlpEntityDetails` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the entities that the `capnlp:` operator of a TV AI query searches for, one row per entity, most frequent entity first. Each row holds the identifier to write after the operator.

### Fields
- `maxrecords::Union{Nothing,Int64}`: the requested number of rows, at least `1`. GDELT can return more rows. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel()`: returns an instance with no `maxrecords`, which is complete, because the one field of the model is optional.
  Use the [`build`](@ref) method, `build(MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, data::NamedTuple)`, to set the `maxrecords` field and to check it.
"""
mutable struct MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    maxrecords::Union{Nothing,Int64}

    # methods -
    MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel() = new(nothing); # no maxrecords. A number that is never set would hold whatever was in memory
end

"""
    mutable struct MyGdeltTelevisionAIClipGalleryEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `ClipGallery` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the seconds of airtime that match a query best, one row per second, with the show, the station, the time, and what the closed captions, the machine transcript, the text on the screen, and the labels of the picture hold for that second.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `maxrecords::Union{Nothing,Int64}`: the largest number of seconds of airtime to return, between `1` and `3000`. Optional; `nothing` leaves it out of the request.
- `sort::Union{Nothing,String}`: the order of the seconds of airtime: `"datedesc"` or `"dateasc"`. GDELT sorts by relevance when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAIClipGalleryEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIClipGalleryEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIClipGalleryEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    maxrecords::Union{Nothing,Int64}
    sort::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAIClipGalleryEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIShowChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `ShowChart` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the share of each television show in the seconds of airtime that match a query, in percent, for the shows with the most matching seconds.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAIShowChartEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIShowChartEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIShowChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAIShowChartEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIStationChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `StationChart` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the number of seconds of airtime of each station of a query that match the query over the search window.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAIStationChartEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIStationChartEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIStationChartEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAIStationChartEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIStationDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `StationDetails` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the television stations that the TV AI API searches, one row per station.

### Fields
The model has no fields.

### Constructors
- `MyGdeltTelevisionAIStationDetailsEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltTelevisionAIStationDetailsEndpointModel)` returns the same.
"""
mutable struct MyGdeltTelevisionAIStationDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # methods -
    MyGdeltTelevisionAIStationDetailsEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltTelevisionAITimelineVolumeEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVol` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the number of seconds of airtime that match a query over time.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAITimelineVolumeEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAITimelineVolumeEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAITimelineVolumeEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAITimelineVolumeEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolHeatmap` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the seconds of airtime that match a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAITimelineVolumeStreamEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolStream` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the timeline of the `TimelineVol` mode. GDELT's web page draws this mode as a streamgraph, and the JSON holds the same series as the `TimelineVol` mode.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAITimelineVolumeStreamEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAITimelineVolumeStreamEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAITimelineVolumeStreamEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAITimelineVolumeStreamEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `TimelineVolNorm` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the seconds of airtime that GDELT analyzed of each station of a query in each time step.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in the requested time zone (UTC by default). Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.
- `datacomb::Union{Nothing,String}`: The value `"combined"` adds up the stations of the query into one series, which GDELT names `Combined`, and the value `"sep"` keeps one series for each station. GDELT keeps the stations apart when it is left out. Optional; `nothing` leaves it out of the request.
- `dateres::Union{Nothing,String}`: the length of a time step: `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`. GDELT takes `"hour"` for a search window of 7 days or less. When it is left out, GDELT picks the length from the length of the search window. Optional; `nothing` leaves it out of the request.
- `timelinesmooth::Union{Nothing,Int64}`: the number of time steps of the moving average that smooths the timeline, between `1` and `30`. GDELT does not smooth the timeline when it is left out. Optional; `nothing` leaves it out of the request.
- `timezoneadj::Union{Nothing,String}`: the time zone of the search window and of the times in the answer, as an offset from UTC, e.g. `"-05:00"` or `"+05:30"`. With this field the times in the table are times of that zone. GDELT uses UTC when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}
    datacomb::Union{Nothing,String}
    dateres::Union{Nothing,String}
    timelinesmooth::Union{Nothing,Int64}
    timezoneadj::Union{Nothing,String}

    # methods -
    MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIVisualEntityDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `VisualEntityDetails` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the labels that the `visual:` operator of a TV AI query searches for, one row per label, most frequent label first.

### Fields
- `maxrecords::Union{Nothing,Int64}`: the requested number of rows, at least `1`. GDELT can return more rows. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltTelevisionAIVisualEntityDetailsEndpointModel()`: returns an instance with no `maxrecords`, which is complete, because the one field of the model is optional.
  Use the [`build`](@ref) method, `build(MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, data::NamedTuple)`, to set the `maxrecords` field and to check it.
"""
mutable struct MyGdeltTelevisionAIVisualEntityDetailsEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    maxrecords::Union{Nothing,Int64}

    # methods -
    MyGdeltTelevisionAIVisualEntityDetailsEndpointModel() = new(nothing); # no maxrecords. A number that is never set would hold whatever was in memory
end

"""
    mutable struct MyGdeltTelevisionAIWordCloudAsrEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloudAsr` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the words that appear most often in the machine transcript of the seconds of airtime that match a query.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionAIWordCloudAsrEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIWordCloudAsrEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIWordCloudAsrEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionAIWordCloudAsrEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIWordCloudCapEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloudCap` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the words that appear most often in the closed captions of the seconds of airtime that match a query.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionAIWordCloudCapEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIWordCloudCapEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIWordCloudCapEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionAIWordCloudCapEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIWordCloudCapNlpEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloudCapNLP` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the entities that appear most often in the closed captions of the seconds of airtime that match a query.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionAIWordCloudCapNlpEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIWordCloudCapNlpEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIWordCloudCapNlpEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionAIWordCloudCapNlpEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIWordCloudOcrEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloudOCR` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the words that appear most often in the text on the screen during the seconds of airtime that match a query.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionAIWordCloudOcrEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIWordCloudOcrEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIWordCloudOcrEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionAIWordCloudOcrEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionAIWordCloudVisualEndpointModel <: AbstractGdeltTelevisionEndpointModel

Endpoint model for the `WordCloudVisual` mode of the GDELT TV AI API, `GET /api/v2/tvai/tvai`.
This endpoint returns the labels that the picture has most often during the seconds of airtime that match a query.

### Fields
- `query::String`: the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`. Each search term starts with the operator that says what the term searches: `asr:` the machine transcript, `cap:` the closed captions, `capnlp:` the entities of the closed captions, `ocr:` the text on the screen, or `visual:` the labels of the picture. The query also takes the operators `station:`, `show:`, and `dow:`, `OR` inside parentheses, and a minus sign that excludes a term.
- `timespan::Union{Nothing,String}`: how far back from now to search: a whole number followed by `h`, `hours`, `d`, `days`, `w`, `weeks`, `m`, `months`, `y`, or `years`, e.g. `"3y"`. Optional; `nothing` leaves it out of the request.
- `startdatetime::Union{Nothing,String}`: the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. The TV AI API searches broadcasts from July 2010 on. Optional; `nothing` leaves it out of the request.
- `enddatetime::Union{Nothing,String}`: the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC. Optional; `nothing` leaves it out of the request.
- `last24::Union{Nothing,Bool}`: The value `true` includes the broadcasts of the last 24 hours, which the Internet Archive may still be processing. The request then carries `last24=yes`. Optional; `nothing` and `false` leave it out of the request.

### Constructors
- `MyGdeltTelevisionAIWordCloudVisualEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionAIWordCloudVisualEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionAIWordCloudVisualEndpointModel <: AbstractGdeltTelevisionEndpointModel

    # data -
    query::String
    timespan::Union{Nothing,String}
    startdatetime::Union{Nothing,String}
    enddatetime::Union{Nothing,String}
    last24::Union{Nothing,Bool}

    # methods -
    MyGdeltTelevisionAIWordCloudVisualEndpointModel() = new(); # empty, the build method sets the fields
end

# === TV AI ABOVE HERE ======================================================= #

# The GKG GeoJSON 1.0 API returns the locations that the news articles of the
# last 24 hours mention. The API has no modes. GDELT reads the names of its
# parameters in capital letters only, so the url method of this model writes
# QUERY where the other url methods write query. The fields of the model are
# in lower case, like the fields of every other model.
# Documentation: https://blog.gdeltproject.org/announcing-our-first-api-gkg-geojson/

# === GKG GEOJSON 1.0 BELOW HERE ============================================= #
"""
    mutable struct MyGdeltGkgGeoJsonEndpointModel <: AbstractGdeltGeoEndpointModel

Endpoint model for the GDELT GKG GeoJSON 1.0 API, `GET /api/v1/gkg_geojson`.
This endpoint returns the locations that the news articles of the last 24 hours mention, with the coordinates of each location. A record is one location in one article, or, with an `outputtype` of `2`, one location in one interval of 15 minutes.

The API does not search the text of an article. It searches the themes, the
person names, and the organization names that the GDELT Global Knowledge Graph
(GKG) holds for the article.

### Fields
- `query::Union{Nothing,String}`: the search terms, separated by commas, e.g. `"FOOD_SECURITY"` or `"lang:Arabic,FOOD_SECURITY"`. A term is a GKG theme, a name, or one of the operators `domain:`, `domainlike:`, `lang:`, `geoname:`, and `excgeoname:`. A phrase is written without quotation marks. GDELT returns every location when it is left out. Optional; `nothing` leaves it out of the request.
- `timespan::Union{Nothing,Int64}`: how far back from now to search, in minutes, between `15` and `1440`. GDELT searches the last `60` minutes when it is left out. Optional; `nothing` leaves it out of the request.
- `outputtype::Union{Nothing,Int64}`: the kind of record: `1` for one record per article and location, or `2` for one record per location and interval of 15 minutes. GDELT returns one record per article and location when it is left out. Optional; `nothing` leaves it out of the request.
- `outputfields::Union{Nothing,String}`: the fields of each record, separated by commas, e.g. `"name,url,tone"`. The fields are `name`, `geores`, `url`, `oneurl`, `domain`, `sharingimage`, `lang`, `themes`, `names`, `tone`, `wordcount`, and `numcounts`. GDELT's answer names some fields differently, e.g. `urltone` for `tone`. Optional; `nothing` leaves it out of the request.
- `gcamvar::Union{Nothing,String}`: a variable of the GDELT Global Content Analysis Measures (GCAM), e.g. `"c8.3"`. For a request whose `outputfields` holds `tone`, GDELT reports this variable in place of the tone. The table of [`MyGdeltGcamCodebookLookupEndpointModel`](@ref) lists the variables. Optional; `nothing` leaves it out of the request.
- `maxrows::Union{Nothing,Int64}`: the largest number of records to return, between `1` and `250000`. GDELT returns up to `30000` records when it is left out. Optional; `nothing` leaves it out of the request.

### Constructors
- `MyGdeltGkgGeoJsonEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltGkgGeoJsonEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltGkgGeoJsonEndpointModel <: AbstractGdeltGeoEndpointModel

    # data -
    query::Union{Nothing,String}
    timespan::Union{Nothing,Int64}
    outputtype::Union{Nothing,Int64}
    outputfields::Union{Nothing,String}
    gcamvar::Union{Nothing,String}
    maxrows::Union{Nothing,Int64}

    # methods -
    MyGdeltGkgGeoJsonEndpointModel() = new(); # empty, the build method sets the fields
end

# === GKG GEOJSON 1.0 ABOVE HERE ============================================= #
