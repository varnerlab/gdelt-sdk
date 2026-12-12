"""
    GdeltSDK

A Julia package for the data of the GDELT Project, https://www.gdeltproject.org:
the query APIs (DOC 2.0, Context 2.0, TV 2.0, TV AI, and GKG GeoJSON 1.0), the
file feeds of GDELT 2.0 and GDELT 1.0, the other datasets that GDELT publishes
as files, and the lookup tables.

Each GDELT endpoint has one model, a type whose name starts with `MyGdelt` and
ends with `EndpointModel`. The [`build`](@ref) method makes a model from a
`NamedTuple` and checks every value. The [`api`](@ref) method sends the
request of a model to GDELT and returns the response as a `DataFrame`. The
[`url`](@ref) method returns the address that the `api` method requests, and
the [`download`](@ref) method saves a GDELT file to disk.

### Example
```julia
using GdeltSDK

client = GdeltClient();
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
articles = api(client, model);
```
"""
module GdeltSDK

    # load external packages -
    import HTTP # make the HTTP calls, and encode text for a URL
    import JSON # parse the JSON text that the GDELT query APIs return
    import Dates: DateTime, Date, now, UTC # the time stamps of the files and the records
    import Dates: format, @dateformat_str # reading and writing a time stamp as text
    import Dates: Day, Minute, Millisecond, unix2datetime # the recorder: the age of a backup, and the 15-minute slots of the batches
    import DataFrames: DataFrame, metadata, metadata! # tables for the responses
    import CodecZlib: GzipDecompressor # unpack the gzip files of GDELT
    import CodecZlib: GzipCompressor, ZlibError # the recorder packs the rows it keeps, and a damaged zip raises ZlibError
    import ZipArchives: ZipReader, zip_names, zip_readentry # unpack the zip files of GDELT
    import OrderedCollections: OrderedDict # keep the keys of a JSON-lines file in the order of the file
    import TOML # read the settings and the filters of the recorder, and write its heartbeat
    import SHA: sha256 # the version of the recorder's filters
    import MD5: md5 # check a GKG zip against the hash in GDELT's list
    import FileWatching: Pidfile # the lock of the recorder's data folder

    # load my codes -
    include("Types.jl")          # the hosts, the client, the error, and the abstract hierarchy
    include("types/Query.jl")    # the models of the query APIs
    include("types/Files.jl")    # the models of the file feeds, and the columns of their files
    include("types/Datasets.jl") # the models of the other datasets and of the lookup tables
    include("Utility.jl")        # unpacking a GDELT file, and turning its text into a table
    include("Factory.jl")        # the client constructor, and what every build(...) method shares
    include("factory/Query.jl")  # the build(...) and url(...) methods of the query APIs
    include("factory/Files.jl")  # the build(...) and url(...) methods of the file feeds
    include("factory/Datasets.jl") # the build(...) and url(...) methods of the other datasets
    include("Handler.jl")        # the functions that process the responses
    include("Network.jl")        # the pacing, the HTTP call, and the api(...) and download(...) methods
    include("Filter.jl")         # the filters of the recorder: which rows of a GKG file to keep
    include("Storage.jl")        # the files of the recorder's data folder, and its lock
    include("Watchdog.jl")       # the heartbeat of the recorder, and the health check
    include("Recorder.jl")       # the recorder: the record loop, and its public methods

    # ---------------------------------------------------------------------
    # what do we export?
    # ---------------------------------------------------------------------

    # the client and the error -
    export GdeltClient, GdeltError

    # the verbs. build makes a model, url builds its address, and api reads it
    # into a table. The fourth verb, download(client, model, directory), saves a
    # file to disk. It is a method of Base.download, so it needs no export -
    export build, url, api

    # the hosts -
    export GDELT_API_BASE_URL, GDELT_DATA_BASE_URL

    # the recorder -
    export GdeltRecorder, GdeltRecorderSettings, GdeltFilters, GdeltRecorderHalt
    export connect_recorder, record!, record_once!, stop!, check_recorder

    # the abstract types -
    export AbstractGdeltEndpointModel, AbstractGdeltQueryEndpointModel
    export AbstractGdeltDocEndpointModel, AbstractGdeltContextEndpointModel
    export AbstractGdeltTelevisionEndpointModel, AbstractGdeltGeoEndpointModel
    export AbstractGdeltFileListEndpointModel, AbstractGdeltFileEndpointModel
    export AbstractGdeltEventsFileEndpointModel, AbstractGdeltGraphFileEndpointModel
    export AbstractGdeltLookupEndpointModel

    # the response handlers -
    export process_articles_response_dataframe, process_images_response_dataframe
    export process_timeline_response_dataframe, process_timeline_raw_response_dataframe
    export process_timeline_info_response_dataframe, process_tonechart_response_dataframe
    export process_wordcloud_response_dataframe
    export process_context_articles_response_dataframe, process_clips_response_dataframe
    export process_stations_response_dataframe, process_chart_response_dataframe
    export process_entities_response_dataframe, process_trending_topics_response_dataframe
    export process_geojson_response_dataframe
    export process_file_list_response_dataframe, process_events_file_response_dataframe
    export process_mentions_file_response_dataframe, process_gkg_file_response_dataframe
    export process_v1_events_file_response_dataframe, process_v1_gkg_file_response_dataframe
    export process_v1_gkg_counts_file_response_dataframe
    export process_json_lines_file_response_dataframe, process_tabbed_file_response_dataframe
    export process_visual_gkg_file_response_dataframe, process_lookup_response_dataframe

    # the columns of the GDELT files, which have no header row -
    export GDELT_EVENT_COLUMNS, GDELT_MENTION_COLUMNS, GDELT_GKG_COLUMNS
    export GDELT_V1_EVENT_COLUMNS, GDELT_V1_GKG_COLUMNS, GDELT_V1_GKG_COUNT_COLUMNS
    export GDELT_FRONTPAGE_GRAPH_COLUMNS, GDELT_WEB_NGRAM_COLUMNS, GDELT_WEB_CHARGRAM_COLUMNS
    export GDELT_TV_NGRAM_COLUMNS, GDELT_TV_NGRAM2_COLUMNS, GDELT_RADIO_NGRAM_COLUMNS
    export GDELT_VISUAL_GKG_COLUMNS, GDELT_GCAM_COLUMNS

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
    export MyGdeltContextArticleListEndpointModel
    export MyGdeltTelevisionClipGalleryEndpointModel
    export MyGdeltTelevisionShowChartEndpointModel
    export MyGdeltTelevisionStationChartEndpointModel
    export MyGdeltTelevisionStationDetailsEndpointModel
    export MyGdeltTelevisionTimelineVolumeEndpointModel
    export MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel
    export MyGdeltTelevisionTimelineVolumeStreamEndpointModel
    export MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel
    export MyGdeltTelevisionTrendingTopicsEndpointModel
    export MyGdeltTelevisionWordCloudEndpointModel
    export MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel
    export MyGdeltTelevisionAIClipGalleryEndpointModel
    export MyGdeltTelevisionAIShowChartEndpointModel
    export MyGdeltTelevisionAIStationChartEndpointModel
    export MyGdeltTelevisionAIStationDetailsEndpointModel
    export MyGdeltTelevisionAITimelineVolumeEndpointModel
    export MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel
    export MyGdeltTelevisionAITimelineVolumeStreamEndpointModel
    export MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel
    export MyGdeltTelevisionAIVisualEntityDetailsEndpointModel
    export MyGdeltTelevisionAIWordCloudAsrEndpointModel
    export MyGdeltTelevisionAIWordCloudCapEndpointModel
    export MyGdeltTelevisionAIWordCloudCapNlpEndpointModel
    export MyGdeltTelevisionAIWordCloudOcrEndpointModel
    export MyGdeltTelevisionAIWordCloudVisualEndpointModel
    export MyGdeltGkgGeoJsonEndpointModel

    # GDELT 2.0 file feeds -
    export MyGdeltLatestFilesEndpointModel
    export MyGdeltMasterFileListEndpointModel
    export MyGdeltEventsFileEndpointModel
    export MyGdeltMentionsFileEndpointModel
    export MyGdeltGkgFileEndpointModel

    # GDELT 1.0 file feeds -
    export MyGdeltV1EventsFileListEndpointModel
    export MyGdeltV1GkgFileListEndpointModel
    export MyGdeltV1EventsFileEndpointModel
    export MyGdeltV1GkgFileEndpointModel
    export MyGdeltV1GkgCountsFileEndpointModel

    # the graphs that GDELT writes each minute -
    export MyGdeltQuotationGraphFileEndpointModel
    export MyGdeltEmbeddedMetadataGraphFileEndpointModel
    export MyGdeltRelationshipGraphFileEndpointModel
    export MyGdeltDifferenceGraphFileEndpointModel
    export MyGdeltWebNGrams3FileEndpointModel
    export MyGdeltArticleListFileEndpointModel

    # the Global Frontpage Graph -
    export MyGdeltFrontpageGraphLatestFilesEndpointModel
    export MyGdeltFrontpageGraphFileEndpointModel

    # the Global Geographic Graph and the Global Entity Graph -
    export MyGdeltGeographicGraphFileListEndpointModel
    export MyGdeltGeographicGraphFileEndpointModel
    export MyGdeltEntityGraphFileListEndpointModel
    export MyGdeltEntityGraphFileEndpointModel

    # the Web NGrams -
    export MyGdeltWebNGramsLatestFilesEndpointModel
    export MyGdeltWebNGramsFileListEndpointModel
    export MyGdeltWebNGramsFileEndpointModel
    export MyGdeltWebCharGramsFileEndpointModel

    # the ngrams of television and radio news -
    export MyGdeltTelevisionNGramsFileListEndpointModel
    export MyGdeltTelevisionNGramsFileEndpointModel
    export MyGdeltTelevisionNGrams2FileListEndpointModel
    export MyGdeltTelevisionNGrams2FileEndpointModel
    export MyGdeltRadioNGramsFileListEndpointModel
    export MyGdeltRadioNGramsFileEndpointModel

    # the Visual Global Knowledge Graph -
    export MyGdeltVisualGkgLatestFilesEndpointModel
    export MyGdeltVisualGkgFileEndpointModel

    # the lookup tables -
    export MyGdeltThemesLookupEndpointModel
    export MyGdeltCountriesLookupEndpointModel
    export MyGdeltLanguagesLookupEndpointModel
    export MyGdeltImageTagsLookupEndpointModel
    export MyGdeltImageWebTagsLookupEndpointModel
    export MyGdeltGcamCodebookLookupEndpointModel

end # module GdeltSDK
