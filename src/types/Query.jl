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

# === DOC 2.0 ABOVE HERE ===================================================== #
