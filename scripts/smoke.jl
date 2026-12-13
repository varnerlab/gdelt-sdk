# =============================================================================
# GdeltSDK | the smoke script: one live request to every endpoint
# =============================================================================
# The tests never call GDELT. This script does: it builds one model of every
# endpoint type, calls api(...) against GDELT, and prints one line per
# endpoint: the name of the model, and the number of rows and of columns of the
# table, or the error.
#
#   julia --project=. --startup-file=no scripts/smoke.jl
#   julia --project=. --startup-file=no scripts/smoke.jl MyGdeltDocArticleListEndpointModel MyGdeltEventsFileEndpointModel
#
# With no argument the script calls every endpoint. With arguments it calls the
# endpoints of the models named.
#
# The script exits with the status 1 when a call fails, or when a call returns
# a table with no rows for an endpoint that is not in MODES_WITHOUT_LIVE_ROWS.
#
# The client waits 10 seconds between two requests to the host of the query
# APIs, so a run of every endpoint takes about 10 minutes when GDELT answers
# each request. Three of the file lists are large: the run downloads about
# 300 MB from GDELT's data host.
#
# The file test/operations.jl includes this script, to check that the SMOKE
# table has one row per endpoint type and that every row builds. The script
# calls GDELT only when it is run as a program.
# =============================================================================
using GdeltSDK
using DataFrames
using Dates

# One row per endpoint type: the model, and the data that the build method
# takes. The data of a row is the request of the fixture of that endpoint in
# scripts/capture_fixtures.jl -
const SMOKE = [
    # DOC 2.0 -
    (model = MyGdeltDocArticleListEndpointModel, data = (query = "inflation", timespan = "1d", maxrecords = 5)),
    (model = MyGdeltDocImageCollageEndpointModel, data = (query = "inflation", timespan = "1d", maxrecords = 5)),
    (model = MyGdeltDocImageCollageInfoEndpointModel, data = (query = "inflation", timespan = "1d", maxrecords = 5)),
    (model = MyGdeltDocImageCollageShareEndpointModel, data = (query = "inflation", timespan = "1d", maxrecords = 5)),
    (model = MyGdeltDocTimelineVolumeEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocTimelineVolumeRawEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocTimelineVolumeInfoEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocTimelineToneEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocTimelineLanguageEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocTimelineSourceCountryEndpointModel, data = (query = "inflation", timespan = "2w")),
    (model = MyGdeltDocToneChartEndpointModel, data = (query = "inflation", timespan = "1d")),
    (model = MyGdeltDocWordCloudImageTagsEndpointModel, data = (query = "inflation", timespan = "1w")),
    (model = MyGdeltDocWordCloudImageWebTagsEndpointModel, data = (query = "inflation", timespan = "1w")),

    # Context 2.0 -
    (model = MyGdeltContextArticleListEndpointModel, data = (query = "inflation", timespan = "1d", maxrecords = 3)),

    # TV 2.0. The archive ends on 2024-10-10, so each search names a week of September 2024 -
    (model = MyGdeltTelevisionClipGalleryEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 5)),
    (model = MyGdeltTelevisionShowChartEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionStationChartEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionStationDetailsEndpointModel, data = NamedTuple()),
    (model = MyGdeltTelevisionTimelineVolumeEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionTimelineVolumeStreamEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionTrendingTopicsEndpointModel, data = NamedTuple()),
    (model = MyGdeltTelevisionWordCloudEndpointModel, data = (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),

    # TV AI -
    (model = MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, data = (maxrecords = 5,)),
    (model = MyGdeltTelevisionAIClipGalleryEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 5)),
    (model = MyGdeltTelevisionAIShowChartEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIStationChartEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIStationDetailsEndpointModel, data = NamedTuple()),
    (model = MyGdeltTelevisionAITimelineVolumeEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAITimelineVolumeStreamEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, data = (maxrecords = 5,)),
    (model = MyGdeltTelevisionAIWordCloudAsrEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIWordCloudCapEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIWordCloudCapNlpEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIWordCloudOcrEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),
    (model = MyGdeltTelevisionAIWordCloudVisualEndpointModel, data = (query = "ocr:\"inflation\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000")),

    # GKG GeoJSON 1.0 -
    (model = MyGdeltGkgGeoJsonEndpointModel, data = (query = "ECON_INFLATION", timespan = 1440, outputfields = "name,url")),

    # the GDELT 2.0 file feeds. GDELT keeps every batch, so the stamp of a batch can stay as it is -
    (model = MyGdeltLatestFilesEndpointModel, data = NamedTuple()),
    (model = MyGdeltMasterFileListEndpointModel, data = (start = DateTime(2026, 12, 12, 14), stop = DateTime(2026, 12, 12, 14, 15))),
    (model = MyGdeltEventsFileEndpointModel, data = (stamp = "20261212141500",)),
    (model = MyGdeltMentionsFileEndpointModel, data = (stamp = "20261212141500",)),
    (model = MyGdeltGkgFileEndpointModel, data = (stamp = "20261212141500",)),

    # the GDELT 1.0 file feeds -
    (model = MyGdeltV1EventsFileListEndpointModel, data = NamedTuple()),
    (model = MyGdeltV1GkgFileListEndpointModel, data = NamedTuple()),
    (model = MyGdeltV1EventsFileEndpointModel, data = (name = "20261211",)),
    (model = MyGdeltV1GkgFileEndpointModel, data = (date = "20261211",)),
    (model = MyGdeltV1GkgCountsFileEndpointModel, data = (date = "20261211",)),

    # the other datasets -
    (model = MyGdeltQuotationGraphFileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltEmbeddedMetadataGraphFileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltRelationshipGraphFileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltDifferenceGraphFileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltWebNGrams3FileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltArticleListFileEndpointModel, data = (stamp = "20261212120100",)),
    (model = MyGdeltFrontpageGraphLatestFilesEndpointModel, data = NamedTuple()),
    (model = MyGdeltFrontpageGraphFileEndpointModel, data = (stamp = "20250601120000",)),
    (model = MyGdeltGeographicGraphFileListEndpointModel, data = NamedTuple()),
    (model = MyGdeltGeographicGraphFileEndpointModel, data = (date = "20261201",)),
    (model = MyGdeltEntityGraphFileListEndpointModel, data = (start = DateTime(2026, 6, 18), stop = DateTime(2026, 6, 19))),
    (model = MyGdeltEntityGraphFileEndpointModel, data = (stamp = "20260618222300",)),
    (model = MyGdeltWebNGramsLatestFilesEndpointModel, data = NamedTuple()),
    (model = MyGdeltWebNGramsFileListEndpointModel, data = (start = DateTime(2026, 12, 12), stop = DateTime(2026, 12, 12, 6))),
    (model = MyGdeltWebNGramsFileEndpointModel, data = (stamp = "20261212144500", kind = "1gram")),
    (model = MyGdeltWebCharGramsFileEndpointModel, data = (stamp = "20261212144500",)),
    (model = MyGdeltTelevisionNGramsFileListEndpointModel, data = (station = "CNN",)),
    (model = MyGdeltTelevisionNGramsFileEndpointModel, data = (date = "20241010", station = "CNN", kind = "1gram")),
    (model = MyGdeltTelevisionNGrams2FileListEndpointModel, data = (date = "20200601",)),
    (model = MyGdeltTelevisionNGrams2FileEndpointModel, data = (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "1gram")),
    (model = MyGdeltRadioNGramsFileListEndpointModel, data = (date = "20200601",)),
    (model = MyGdeltRadioNGramsFileEndpointModel, data = (show = "BBC_World_Service_20200601_000000", kind = "1gram")),
    (model = MyGdeltVisualGkgLatestFilesEndpointModel, data = NamedTuple()),
    (model = MyGdeltVisualGkgFileEndpointModel, data = (stamp = "20220222160000",)),

    # the lookup tables -
    (model = MyGdeltThemesLookupEndpointModel, data = NamedTuple()),
    (model = MyGdeltCountriesLookupEndpointModel, data = NamedTuple()),
    (model = MyGdeltLanguagesLookupEndpointModel, data = NamedTuple()),
    (model = MyGdeltImageTagsLookupEndpointModel, data = NamedTuple()),
    (model = MyGdeltImageWebTagsLookupEndpointModel, data = NamedTuple()),
    (model = MyGdeltGcamCodebookLookupEndpointModel, data = NamedTuple()),
];

# The endpoints that answer a request with no rows, for which a table with no
# rows is not a failure:
#   - The ImageCollage, ImageCollageInfo, WordCloudImageTags, and
#     WordCloudImageWebTags modes of DOC 2.0 read the images that the GDELT
#     Visual Global Knowledge Graph processed. The newest file of that graph is
#     dated 2022-02-22, outside the recent windows requested by this script.
#   - Each list of topics of the TrendingTopics mode of TV 2.0 was empty on
#     2026-12-12. The television archive ends on 2024-10-10.
const MODES_WITHOUT_LIVE_ROWS = [
    MyGdeltDocImageCollageEndpointModel,
    MyGdeltDocImageCollageInfoEndpointModel,
    MyGdeltDocWordCloudImageTagsEndpointModel,
    MyGdeltDocWordCloudImageWebTagsEndpointModel,
    MyGdeltTelevisionTrendingTopicsEndpointModel,
];

"""
    smoke_line(client::GdeltClient, row::NamedTuple) -> Tuple{String,Bool}

Call the endpoint of one row of `SMOKE` against GDELT. Returns the line to
print for the endpoint, and `true` when the call passed: the call returned a
table, and the table has a row or the endpoint is in `MODES_WITHOUT_LIVE_ROWS`.
"""
function smoke_line(client::GdeltClient, row::NamedTuple)::Tuple{String,Bool}

    name = rpad(string(nameof(row.model)), 58);

    table = nothing;
    try
        table = api(client, build(row.model, row.data));
    catch exception
        return (name * "ERROR " * first(sprint(showerror, exception), 300), false);
    end

    line = name * lpad(nrow(table), 9) * " rows" * lpad(ncol(table), 4) * " columns";
    if (nrow(table) == 0 && in(row.model, MODES_WITHOUT_LIVE_ROWS) == false)
        return (line * "  NO ROWS", false);
    end

    return (line, true);
end

"""
    main(arguments::Vector{String}) -> Int

Call the endpoint of each row of `SMOKE`, or of the rows whose model is named
in `arguments`, and print one line per endpoint. Returns the exit status: `0`
when every call passed, and `1` otherwise.
"""
function main(arguments::Vector{String})::Int

    # an argument that names no model is a typo -
    known = String[];
    for row ∈ SMOKE
        push!(known, string(nameof(row.model)));
    end
    for argument ∈ arguments
        if (in(argument, known) == false)
            println("$(argument) is not the name of an endpoint model.");
            return 1;
        end
    end

    client = GdeltClient(min_interval_seconds = 10.0);

    failures = 0;
    for row ∈ SMOKE

        if (isempty(arguments) == false && in(string(nameof(row.model)), arguments) == false)
            continue;
        end

        line, passed = smoke_line(client, row);
        println(line);
        flush(stdout);
        if (passed == false)
            failures += 1;
        end
    end

    if (failures > 0)
        println("$(failures) endpoints failed.");
        return 1;
    end

    println("every endpoint answered.");
    return 0;
end

# call GDELT only when this file is run as a program -
if (abspath(PROGRAM_FILE) == @__FILE__)
    exit(main(ARGS));
end
