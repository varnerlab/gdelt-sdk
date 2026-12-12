module GdeltSDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import JSON # parse the JSON text that the GDELT query APIs return
    import Dates: DateTime, Date, now, UTC # the time stamps of the files and the records
    import Dates: format, @dateformat_str # reading and writing a time stamp as text
    import DataFrames: DataFrame, metadata, metadata! # tables for the responses

    # load my codes -
    include("Types.jl")      # the hosts, the client, the error, and the abstract hierarchy
    include("Factory.jl")    # the constructor of the client that checks its values
    include("Network.jl")    # the pacing, the HTTP call with its retries

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client and the error -
    export GdeltClient, GdeltError

    # the hosts -
    export GDELT_API_BASE_URL, GDELT_DATA_BASE_URL

    # the abstract types -
    export AbstractGdeltEndpointModel, AbstractGdeltQueryEndpointModel
    export AbstractGdeltDocEndpointModel, AbstractGdeltContextEndpointModel
    export AbstractGdeltTelevisionEndpointModel, AbstractGdeltGeoEndpointModel
    export AbstractGdeltFileListEndpointModel, AbstractGdeltFileEndpointModel
    export AbstractGdeltEventsFileEndpointModel, AbstractGdeltGraphFileEndpointModel
    export AbstractGdeltLookupEndpointModel

end # module GdeltSDK
