module GdeltSDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import JSON # parse the JSON text that the GDELT query APIs return
    import Dates: DateTime, Date, now, UTC # the time stamps of the files and the records
    import Dates: format, @dateformat_str # reading and writing a time stamp as text
    import DataFrames: DataFrame, metadata, metadata! # tables for the responses

    # load my codes -
    include("Types.jl")          # the hosts, the client, the error, and the abstract hierarchy
    include("types/Query.jl")    # the models of the query APIs
    include("Factory.jl")        # the client constructor, and what every build(...) method shares
    include("factory/Query.jl")  # the build(...) and url(...) methods of the query APIs
    include("Handler.jl")        # the functions that process the responses
    include("Network.jl")        # the pacing, the HTTP call with its retries, and the api(...) method

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client and the error -
    export GdeltClient, GdeltError

    # the verbs. build makes a model, url builds its address, and api reads -
    export build, url, api

    # the hosts -
    export GDELT_API_BASE_URL, GDELT_DATA_BASE_URL

    # the abstract types -
    export AbstractGdeltEndpointModel, AbstractGdeltQueryEndpointModel
    export AbstractGdeltDocEndpointModel, AbstractGdeltContextEndpointModel
    export AbstractGdeltTelevisionEndpointModel, AbstractGdeltGeoEndpointModel
    export AbstractGdeltFileListEndpointModel, AbstractGdeltFileEndpointModel
    export AbstractGdeltEventsFileEndpointModel, AbstractGdeltGraphFileEndpointModel
    export AbstractGdeltLookupEndpointModel

    # the response handlers -
    export process_articles_response_dataframe, process_shared_images_response_dataframe
    export process_timeline_response_dataframe, process_timeline_raw_response_dataframe
    export process_timeline_info_response_dataframe, process_tonechart_response_dataframe
    export process_wordcloud_response_dataframe

    # the endpoint models -

    # DOC 2.0 endpoints -
    export MyGdeltDocArticleListEndpointModel
    export MyGdeltDocImageCollageEndpointModel
    export MyGdeltDocImageCollageInfoEndpointModel
    export MyGdeltDocImageCollageShareEndpointModel
    export MyGdeltDocTimelineVolumeEndpointModel
    export MyGdeltDocTimelineVolumeRawEndpointModel
    export MyGdeltDocTimelineVolumeInfoEndpointModel
    export MyGdeltDocTimelineToneEndpointModel
    export MyGdeltDocTimelineLanguageEndpointModel
    export MyGdeltDocTimelineSourceCountryEndpointModel
    export MyGdeltDocToneChartEndpointModel
    export MyGdeltDocWordCloudImageTagsEndpointModel
    export MyGdeltDocWordCloudImageWebTagsEndpointModel

end # module GdeltSDK
