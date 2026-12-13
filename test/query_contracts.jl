# =============================================================================
# GdeltSDK | published query parameters and the saved responses
# =============================================================================
using GdeltSDK
import HTTP

module FixtureCaptureTests
include(joinpath(@__DIR__, "..", "scripts", "capture_fixtures.jl"));
end

@testset "Published GDELT query parameters" begin
    doc = MyGdeltDocArticleListEndpointModel;
    @test build(doc, (query = "inflation", timespan = "1week")).timespan == "1week"
    @test_throws ArgumentError build(doc, (query = "inflation", timespan = "14min"))
    @test_throws ArgumentError build(doc, (query = "a",))
    for image ∈ (MyGdeltDocImageCollageEndpointModel, MyGdeltDocImageCollageInfoEndpointModel,
                 MyGdeltDocImageCollageShareEndpointModel)
        @test_throws ArgumentError build(image, (query = "inflation", sort = "hybridrel"))
    end
    context = MyGdeltContextArticleListEndpointModel;
    @test build(context, (query = "inflation", timespan = "24H")).timespan == "24H"
    @test build(context, (query = "inflation", searchlang = "HAITIAN_CREOLE")).searchlang == "HAITIAN_CREOLE"
    @test_throws ArgumentError build(context, (query = "inflation", searchlang = "not-a-language"))

    tv = MyGdeltTelevisionTimelineVolumeEndpointModel;
    @test build(tv, (query = "inflation", timelinesmooth = 0)).timelinesmooth == 0
    @test build(tv, (query = "inflation", timespan = "168h", dateres = "hour")).dateres == "hour"
    @test_throws ArgumentError build(tv, (query = "inflation", timespan = "8d", dateres = "hour"))
    @test_throws ArgumentError build(tv, (query = "inflation", startdatetime = "20240901000000",
        enddatetime = "20240908000001", dateres = "hour"))
    clips = MyGdeltTelevisionClipGalleryEndpointModel;
    @test endswith(url(GdeltClient(), build(clips, (query = "inflation", timezoneadj = "-05:00"))), "timezoneadj=-05%3A00")
    geo = MyGdeltGkgGeoJsonEndpointModel;
    @test endswith(url(GdeltClient(), build(geo, (query = "", gcamvar = "c8.3"))), "?QUERY=&GCAMVAR=c8.3")
end

@testset "DOC history and TV response units" begin
    @test occursin("2017", string(Base.Docs.doc(AbstractGdeltDocEndpointModel)))
    for model ∈ (MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, MyGdeltTelevisionAIVisualEntityDetailsEndpointModel)
        @test occursin("more rows", string(Base.Docs.doc(model)))
    end
    doc = string(Base.Docs.doc(MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel));
    @test !occursin("returns percents", doc)
end

@testset "An HTTP 200 error preserves an existing capture" begin
    answer = Ref("{\"articles\":[]}");
    port, socket = HTTP.Sockets.listenany(HTTP.Sockets.localhost, 0);
    server = HTTP.serve!(request -> HTTP.Response(200, answer[]), socket);
    try
        mktempdir() do directory
            file = joinpath(directory, "doc_artlist.json");
            address = "http://127.0.0.1:$(port)/";
            FixtureCaptureTests.capture("doc_artlist.json", address, :whole; directory = directory);
            for invalid ∈ ("Your query was too short or too long.", "[]", "{\"error\":\"bad query\"}")
                answer[] = invalid;
                @test_throws ArgumentError FixtureCaptureTests.capture("doc_artlist.json", address, :whole; directory = directory)
                @test read(file, String) == "{\"articles\":[]}"
            end
            answer[] = read(joinpath(@__DIR__, "fixtures", "doc_error.txt"), String);
            error_file = joinpath(directory, "doc_error.txt");
            FixtureCaptureTests.capture("doc_error.txt", address, :whole; directory = directory);
            @test read(error_file, String) == answer[]
        end
    finally
        close(server);
    end
end
