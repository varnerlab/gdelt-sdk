# =============================================================================
# GdeltSDK | the types
# =============================================================================
# The hosts, the client, the error, and the abstract hierarchy that `url` and
# `api` dispatch on. The endpoint models are in src/types/, one file for each
# kind of GDELT source.
#
# Every endpoint model has an empty constructor, e.g.
# MyGdeltDocArticleListEndpointModel(), and is made with a build(...) method
# from src/factory/, which fills in the fields from a NamedTuple and checks
# every value.
#
# A required field of an endpoint model is typed directly, e.g. query::String.
# An optional field is typed Union{Nothing,T}. The build method sets an optional
# field to nothing when the data leaves its key out, and a field that is nothing
# is left out of the request, so GDELT applies its own default.
# =============================================================================
# --- PUBLIC TYPES BELOW HERE ---------------------------------------------------------------------------------- #

# === CONSTANTS BELOW HERE =================================================== #
"""
    GDELT_API_BASE_URL

The host of the GDELT query APIs: DOC 2.0, Context 2.0, TV 2.0, TV AI, and
GKG GeoJSON 1.0. GDELT accepts one request every 5 seconds on this host, and
answers HTTP `429` to a client that sends requests faster.
"""
const GDELT_API_BASE_URL = "https://api.gdeltproject.org";

"""
    GDELT_DATA_BASE_URL

The host of the GDELT files: the file lists, the events, mentions, and GKG
files, the other datasets, and the lookup tables.
"""
const GDELT_DATA_BASE_URL = "https://data.gdeltproject.org";

# === CONSTANTS ABOVE HERE =================================================== #

# === THE CLIENT AND THE ERROR BELOW HERE ==================================== #
"""
    mutable struct GdeltClient

The hosts and the request settings of a GDELT session. GDELT needs no key, so
the client holds no credentials. Build a client with the keyword constructor,
`GdeltClient(; kwargs...)`, which checks every value.

### Fields
- `api_base_url::String`: the host of the query APIs. The default is [`GDELT_API_BASE_URL`](@ref).
- `data_base_url::String`: the host of the files. The default is [`GDELT_DATA_BASE_URL`](@ref).
- `user_agent::String`: the value of the `User-Agent` header of each request.
- `timeout_seconds::Float64`: the connection and read timeouts, in seconds. The keyword constructor rounds a positive fraction up to a whole second.
- `min_interval_seconds::Float64`: the shortest time between two requests to the host of the query APIs. The package keeps one clock for each host, so two clients in one Julia session share the clock.
- `retry_wait_seconds::Vector{Float64}`: how long to wait before each retry of a request that failed with HTTP `429`, with an HTTP status of `500` or above, or with no response. The number of entries is the number of retries.

### Constructors
- `GdeltClient(api_base_url::String, data_base_url::String, user_agent::String, timeout_seconds::Float64, min_interval_seconds::Float64, retry_wait_seconds::Vector{Float64})`: returns a client with these values, unchecked.
- `GdeltClient(; kwargs...)`: returns a client with the defaults, and with any field named as a keyword set to the value given. This constructor checks every value.
"""
mutable struct GdeltClient

    # where the requests go -
    api_base_url::String
    data_base_url::String

    # how the requests are sent -
    user_agent::String
    timeout_seconds::Float64
    min_interval_seconds::Float64
    retry_wait_seconds::Vector{Float64}

    function GdeltClient(api_base_url::String, data_base_url::String, user_agent::String,
        timeout_seconds::Float64, min_interval_seconds::Float64,
        retry_wait_seconds::Vector{Float64})

        # build the client empty, then set each field by name, so that each
        # value can be checked against its field by reading one line -
        client = new();

        client.api_base_url = api_base_url;
        client.data_base_url = data_base_url;
        client.user_agent = user_agent;
        client.timeout_seconds = timeout_seconds;
        client.min_interval_seconds = min_interval_seconds;
        client.retry_wait_seconds = retry_wait_seconds;

        return client;
    end
end

"""
    struct GdeltError <: Exception

A request to GDELT that failed. The error says whether GDELT answered: the
`status` field holds the HTTP status of the answer, and holds `nothing` when
no answer came back, e.g. when the name of the host did not resolve or the
connection was refused.

### Fields
- `status::Union{Nothing,Int}`: the HTTP status of the response, or `nothing` when there was no response.
- `url::String`: the address of the request.
- `message::String`: the first 300 characters of the response body, or of the transport error.
"""
struct GdeltError <: Exception
    status::Union{Nothing,Int}
    url::String
    message::String
end

"""
    Base.showerror(io::IO, error::GdeltError)

Print a [`GdeltError`](@ref) on one line: the HTTP status and the address when
GDELT answered, and "no response" and the address when GDELT did not. The
message of the error follows the address, when the error has a message.
"""
function Base.showerror(io::IO, error::GdeltError)

    # no status means that no response came back -
    if (isnothing(error.status) == true)
        print(io, "GdeltError: no response from $(error.url)");
    else
        print(io, "GdeltError: HTTP $(error.status) from $(error.url)");
    end

    # an answer can come with no text, e.g. the HTTP 404 of the data host -
    if (isempty(error.message) == false)
        print(io, ": $(error.message)");
    end

    return nothing;
end

# === THE CLIENT AND THE ERROR ABOVE HERE ==================================== #

# === THE ABSTRACT HIERARCHY BELOW HERE ====================================== #
"""
    AbstractGdeltEndpointModel

The root of every endpoint model in this package. The [`url`](@ref) and
[`api`](@ref) methods dispatch on this type, so a model of any endpoint can be
passed to either method.

An endpoint is one URL pattern that returns one table shape, and each endpoint
has one model. The tree below the root follows the kinds of GDELT source:

```
AbstractGdeltEndpointModel
├── AbstractGdeltQueryEndpointModel          the query APIs
│   ├── AbstractGdeltDocEndpointModel            DOC 2.0: articles, images, timelines, tone
│   ├── AbstractGdeltContextEndpointModel        Context 2.0: sentences
│   ├── AbstractGdeltTelevisionEndpointModel     TV 2.0 and TV AI
│   └── AbstractGdeltGeoEndpointModel            GKG GeoJSON 1.0
├── AbstractGdeltFileListEndpointModel       a table of the files of a dataset
├── AbstractGdeltFileEndpointModel           the rows of one file
│   ├── AbstractGdeltEventsFileEndpointModel     GDELT 1.0 and 2.0 events, mentions, and GKG
│   └── AbstractGdeltGraphFileEndpointModel      the other datasets
└── AbstractGdeltLookupEndpointModel         the lookup tables
```

Dispatching on a branch is how you write a function for a whole kind of
source. A function that saves every file a caller reads takes an
`AbstractGdeltFileEndpointModel`, and picks up a new dataset without being
changed.
"""
abstract type AbstractGdeltEndpointModel end

"""
    AbstractGdeltQueryEndpointModel <: AbstractGdeltEndpointModel

Endpoints of the GDELT query APIs on the host [`GDELT_API_BASE_URL`](@ref). A
query API takes a search query and a mode, and each mode returns a different
table, so each mode is one endpoint. Requests to these endpoints are paced.
"""
abstract type AbstractGdeltQueryEndpointModel <: AbstractGdeltEndpointModel end

"""
    AbstractGdeltDocEndpointModel <: AbstractGdeltQueryEndpointModel

Endpoints of the DOC 2.0 API, which searches the full text of the online news
that GDELT monitored. GDELT documents search windows starting on January 1,
2017. Non-timeline modes search the final three months of the requested window.
"""
abstract type AbstractGdeltDocEndpointModel <: AbstractGdeltQueryEndpointModel end

"""
    AbstractGdeltContextEndpointModel <: AbstractGdeltQueryEndpointModel

Endpoints of the Context 2.0 API, which searches online news sentence by
sentence and returns the sentences that match.
"""
abstract type AbstractGdeltContextEndpointModel <: AbstractGdeltQueryEndpointModel end

"""
    AbstractGdeltTelevisionEndpointModel <: AbstractGdeltQueryEndpointModel

Endpoints of the TV 2.0 API and the TV AI API, which search the closed
captions and the visual annotations of the television news in the Internet
Archive's Television News Archive.
"""
abstract type AbstractGdeltTelevisionEndpointModel <: AbstractGdeltQueryEndpointModel end

"""
    AbstractGdeltGeoEndpointModel <: AbstractGdeltQueryEndpointModel

Endpoints that return the locations mentioned in news coverage as GeoJSON.
"""
abstract type AbstractGdeltGeoEndpointModel <: AbstractGdeltQueryEndpointModel end

"""
    AbstractGdeltFileListEndpointModel <: AbstractGdeltEndpointModel

Endpoints that return a table of the files of a dataset, one row per file,
with the time, the address, and the name of each file, and the size and the
MD5 hash where GDELT publishes them.
"""
abstract type AbstractGdeltFileListEndpointModel <: AbstractGdeltEndpointModel end

"""
    AbstractGdeltFileEndpointModel <: AbstractGdeltEndpointModel

Endpoints that return the rows of one file of a dataset. A file model names
its file by a time stamp or a date, [`api`](@ref) downloads and unpacks the
file in memory, and [`download`](@ref) saves the file as GDELT serves it.
"""
abstract type AbstractGdeltFileEndpointModel <: AbstractGdeltEndpointModel end

"""
    AbstractGdeltEventsFileEndpointModel <: AbstractGdeltFileEndpointModel

Endpoints that return one events, mentions, or Global Knowledge Graph (GKG)
file of GDELT 1.0 or GDELT 2.0. These files are tab-separated, and their
column names come from the GDELT codebooks.
"""
abstract type AbstractGdeltEventsFileEndpointModel <: AbstractGdeltFileEndpointModel end

"""
    AbstractGdeltGraphFileEndpointModel <: AbstractGdeltFileEndpointModel

Endpoints that return one file of another GDELT dataset, e.g. the Global
Quotation Graph or the Web NGrams.
"""
abstract type AbstractGdeltGraphFileEndpointModel <: AbstractGdeltFileEndpointModel end

"""
    AbstractGdeltLookupEndpointModel <: AbstractGdeltEndpointModel

Endpoints that return a lookup table, e.g. the list of GKG themes. A lookup
model has no fields.
"""
abstract type AbstractGdeltLookupEndpointModel <: AbstractGdeltEndpointModel end

# === THE ABSTRACT HIERARCHY ABOVE HERE ====================================== #

# --- PUBLIC TYPES ABOVE HERE ---------------------------------------------------------------------------------- #
