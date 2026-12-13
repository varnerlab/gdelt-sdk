# =============================================================================
# GdeltSDK | every endpoint model, checked by reflection
# =============================================================================
# The tests of the other files check each endpoint one by one. The tests of
# this file find every endpoint model that the package exports, and check that
# each model has what an endpoint needs: a docstring, a build method, a url
# method, a default handler, a saved GDELT response that the api method turns
# into a table, and a row in the table of the smoke script.
# =============================================================================
using GdeltSDK
using DataFrames
using Dates

import HTTP

# the SMOKE table and the MODES_WITHOUT_LIVE_ROWS list. Including the script calls no endpoint -
include(joinpath(dirname(@__DIR__), "scripts", "smoke.jl"));

# Every endpoint model in the package, found by reflection, so that a newly
# written endpoint is checked without a change to this list -
const ENDPOINT_TYPES = begin
    types = Any[];
    for name ∈ names(GdeltSDK; all = false)
        value = getfield(GdeltSDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false &&
            value <: AbstractGdeltEndpointModel)
            push!(types, value);
        end
    end
    types
end

# the largest fixture, in bytes. A fixture of a query API is a whole GDELT response, and the largest is the
# timeline of two weeks by source country, with one series for each of 114 countries -
const MAX_FIXTURE_BYTES = 73728;

# the saved GDELT response of each endpoint model, a file of test/fixtures/ -
const FIXTURE_OF = Dict{Type,String}(
    # DOC 2.0 -
    MyGdeltDocArticleListEndpointModel => "doc_artlist.json",
    MyGdeltDocImageCollageEndpointModel => "doc_imagecollage.json",
    MyGdeltDocImageCollageInfoEndpointModel => "doc_imagecollageinfo.json",
    MyGdeltDocImageCollageShareEndpointModel => "doc_imagecollageshare.json",
    MyGdeltDocTimelineVolumeEndpointModel => "doc_timelinevol.json",
    MyGdeltDocTimelineVolumeRawEndpointModel => "doc_timelinevolraw.json",
    MyGdeltDocTimelineVolumeInfoEndpointModel => "doc_timelinevolinfo.json",
    MyGdeltDocTimelineToneEndpointModel => "doc_timelinetone.json",
    MyGdeltDocTimelineLanguageEndpointModel => "doc_timelinelang.json",
    MyGdeltDocTimelineSourceCountryEndpointModel => "doc_timelinesourcecountry.json",
    MyGdeltDocToneChartEndpointModel => "doc_tonechart.json",
    MyGdeltDocWordCloudImageTagsEndpointModel => "doc_wordcloudimagetags.json",
    MyGdeltDocWordCloudImageWebTagsEndpointModel => "doc_wordcloudimagewebtags.json",

    # Context 2.0 -
    MyGdeltContextArticleListEndpointModel => "context_artlist.json",

    # TV 2 -
    MyGdeltTelevisionClipGalleryEndpointModel => "tv_clipgallery.json",
    MyGdeltTelevisionShowChartEndpointModel => "tv_showchart.json",
    MyGdeltTelevisionStationChartEndpointModel => "tv_stationchart.json",
    MyGdeltTelevisionStationDetailsEndpointModel => "tv_stationdetails.json",
    MyGdeltTelevisionTimelineVolumeEndpointModel => "tv_timelinevol.json",
    MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel => "tv_timelinevolheatmap.json",
    MyGdeltTelevisionTimelineVolumeStreamEndpointModel => "tv_timelinevolstream.json",
    MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel => "tv_timelinevolnorm.json",
    MyGdeltTelevisionTrendingTopicsEndpointModel => "tv_trendingtopics.json",
    MyGdeltTelevisionWordCloudEndpointModel => "tv_wordcloud.json",

    # TV AI -
    MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel => "tvai_capnlpentitydetails.json",
    MyGdeltTelevisionAIClipGalleryEndpointModel => "tvai_clipgallery.json",
    MyGdeltTelevisionAIShowChartEndpointModel => "tvai_showchart.json",
    MyGdeltTelevisionAIStationChartEndpointModel => "tvai_stationchart.json",
    MyGdeltTelevisionAIStationDetailsEndpointModel => "tvai_stationdetails.json",
    MyGdeltTelevisionAITimelineVolumeEndpointModel => "tvai_timelinevol.json",
    MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel => "tvai_timelinevolheatmap.json",
    MyGdeltTelevisionAITimelineVolumeStreamEndpointModel => "tvai_timelinevolstream.json",
    MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel => "tvai_timelinevolnorm.json",
    MyGdeltTelevisionAIVisualEntityDetailsEndpointModel => "tvai_visualentitydetails.json",
    MyGdeltTelevisionAIWordCloudAsrEndpointModel => "tvai_wordcloudasr.json",
    MyGdeltTelevisionAIWordCloudCapEndpointModel => "tvai_wordcloudcap.json",
    MyGdeltTelevisionAIWordCloudCapNlpEndpointModel => "tvai_wordcloudcapnlp.json",
    MyGdeltTelevisionAIWordCloudOcrEndpointModel => "tvai_wordcloudocr.json",
    MyGdeltTelevisionAIWordCloudVisualEndpointModel => "tvai_wordcloudvisual.json",

    # GKG GeoJSON 1.0 -
    MyGdeltGkgGeoJsonEndpointModel => "gkg_geojson.json",

    # the GDELT 2 -
    MyGdeltLatestFilesEndpointModel => "lastupdate.txt",
    MyGdeltMasterFileListEndpointModel => "masterfilelist.txt",
    MyGdeltEventsFileEndpointModel => "v2_events.zip",
    MyGdeltMentionsFileEndpointModel => "v2_mentions.zip",
    MyGdeltGkgFileEndpointModel => "v2_gkg.zip",

    # the GDELT 1.0 file feeds -
    MyGdeltV1EventsFileListEndpointModel => "v1_events_filesizes.txt",
    MyGdeltV1GkgFileListEndpointModel => "v1_gkg_filesizes.txt",
    MyGdeltV1EventsFileEndpointModel => "v1_events.zip",
    MyGdeltV1GkgFileEndpointModel => "v1_gkg.zip",
    MyGdeltV1GkgCountsFileEndpointModel => "v1_gkgcounts.zip",

    # the other datasets -
    MyGdeltQuotationGraphFileEndpointModel => "gqg.json.gz",
    MyGdeltEmbeddedMetadataGraphFileEndpointModel => "gemg.json.gz",
    MyGdeltRelationshipGraphFileEndpointModel => "grg.json.gz",
    MyGdeltDifferenceGraphFileEndpointModel => "gdg.json.gz",
    MyGdeltWebNGrams3FileEndpointModel => "web_ngrams3.json.gz",
    MyGdeltArticleListFileEndpointModel => "gal.json.gz",
    MyGdeltFrontpageGraphLatestFilesEndpointModel => "gfg_lastupdate.txt",
    MyGdeltFrontpageGraphFileEndpointModel => "gfg.txt.gz",
    MyGdeltGeographicGraphFileListEndpointModel => "ggg_masterfilelist.txt",
    MyGdeltGeographicGraphFileEndpointModel => "ggg.json.gz",
    MyGdeltEntityGraphFileListEndpointModel => "geg_masterfilelist.txt",
    MyGdeltEntityGraphFileEndpointModel => "geg.json.gz",
    MyGdeltWebNGramsLatestFilesEndpointModel => "web_ngrams_lastupdate.txt",
    MyGdeltWebNGramsFileListEndpointModel => "web_ngrams_masterfilelist.txt",
    MyGdeltWebNGramsFileEndpointModel => "web_ngrams_1gram.txt.gz",
    MyGdeltWebCharGramsFileEndpointModel => "web_chargrams.txt.gz",
    MyGdeltTelevisionNGramsFileListEndpointModel => "tv_ngrams_filelist.txt",
    MyGdeltTelevisionNGramsFileEndpointModel => "tv_ngrams_1gram.txt.gz",
    MyGdeltTelevisionNGrams2FileListEndpointModel => "tv_ngrams2_inventory.txt",
    MyGdeltTelevisionNGrams2FileEndpointModel => "tv_ngrams2_1gram.txt.gz",
    MyGdeltRadioNGramsFileListEndpointModel => "radio_ngrams_inventory.txt",
    MyGdeltRadioNGramsFileEndpointModel => "radio_ngrams_1gram.txt.gz",
    MyGdeltVisualGkgLatestFilesEndpointModel => "vgkg_lastupdate.txt",
    MyGdeltVisualGkgFileEndpointModel => "vgkg.csv.gz",

    # the lookup tables -
    MyGdeltThemesLookupEndpointModel => "lookup_gkgthemes.txt",
    MyGdeltCountriesLookupEndpointModel => "lookup_countries.txt",
    MyGdeltLanguagesLookupEndpointModel => "lookup_languages.txt",
    MyGdeltImageTagsLookupEndpointModel => "lookup_imagetags.txt",
    MyGdeltImageWebTagsLookupEndpointModel => "lookup_imagewebtags.txt",
    MyGdeltGcamCodebookLookupEndpointModel => "lookup_gcam.txt",
);

# the body that the local server sends, set to the fixture of the model under test -
const ANSWER = Ref(UInt8[]);

"""
    answer_with_fixture(request::HTTP.Request) -> HTTP.Response

Serve each V1 checksum inventory at its own URL. Other requests receive the sample selected in `ANSWER`.
"""
function answer_with_fixture(request::HTTP.Request)::HTTP.Response
    if request.target == "/events/md5sums"
        return HTTP.Response(200, fixture("v1_events_md5sums.txt"));
    elseif request.target == "/gkg/md5sums"
        return HTTP.Response(200, fixture("v1_gkg_md5sums.txt"));
    end
    return HTTP.Response(200, ANSWER[]);
end

@testset "every endpoint model has a docstring, its methods, and a fixture" begin

    @test length(ENDPOINT_TYPES) >= 60
    @test length(FIXTURE_OF) == length(ENDPOINT_TYPES)

    @testset "$(model)" for model ∈ ENDPOINT_TYPES

        # the name -
        name = string(nameof(model));
        @test startswith(name, "MyGdelt")
        @test endswith(name, "EndpointModel")

        # the docstring -
        text = string(Docs.doc(model));
        @test length(split(strip(text), '\n')) >= 3
        @test occursin("### Fields", text)
        @test occursin("### Constructors", text)

        # the three methods of an endpoint. A query API and a list send text, a file sends bytes -
        @test hasmethod(build, Tuple{Type{model},NamedTuple})
        @test hasmethod(url, Tuple{GdeltClient,model})
        @test hasmethod(GdeltSDK._default_handler, Tuple{Type{model},String}) ||
            hasmethod(GdeltSDK._default_handler, Tuple{Type{model},Vector{UInt8}})

        # the saved response -
        @test haskey(FIXTURE_OF, model)
        if (haskey(FIXTURE_OF, model) == true)
            path = joinpath(@__DIR__, "fixtures", FIXTURE_OF[model]);
            @test isfile(path)
            @test filesize(path) <= MAX_FIXTURE_BYTES
        end
    end
end

@testset "every export has a docstring" begin

    documented = Docs.meta(GdeltSDK);
    @testset "$(name)" for name ∈ names(GdeltSDK)
        @test haskey(documented, Docs.Binding(GdeltSDK, name))
    end
end

@testset "the smoke script has one row per endpoint model, and every row builds" begin

    models = Any[];
    for row ∈ SMOKE
        push!(models, row.model);
    end
    @test length(models) == length(ENDPOINT_TYPES)
    @test Set(models) == Set(ENDPOINT_TYPES)
    @test issubset(MODES_WITHOUT_LIVE_ROWS, ENDPOINT_TYPES)

    # the data of each row passes the checks of build and of url -
    client = GdeltClient();
    @testset "$(row.model)" for row ∈ SMOKE
        address = url(client, build(row.model, row.data));
        @test startswith(address, "https://api.gdeltproject.org/") || startswith(address, "https://data.gdeltproject.org/") ||
            startswith(address, "http://data.gdeltproject.org/")
    end

    # an argument that names no model stops the script before any request -
    @test redirect_stdout(() -> main(["MyGdeltNoSuchEndpointModel"]), devnull) == 1
end

@testset "api returns a table from the fixture of every endpoint model" begin

    # a server that answers every request with the fixture of the model under test -
    server, base_url = start_server(answer_with_fixture);
    try
        @testset "$(row.model)" for row ∈ SMOKE
            ANSWER[] = fixture(FIXTURE_OF[row.model]);
            table = api(test_client(base_url), build(row.model, row.data));
            @test table isa DataFrame
            @test ncol(table) >= 1
        end
    finally
        close(server);
    end
end
