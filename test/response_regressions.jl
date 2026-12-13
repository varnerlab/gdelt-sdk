# =============================================================================
# GdeltSDK | archived response formats and complete file transfers
# =============================================================================
using Dates
using DataFrames
using GdeltSDK
using Test
import JSON

@testset "the February 2016 Visual GKG preserves its JSON field" begin
    body = fixture("vgkg_20160212213000.csv.gz");
    table = process_visual_gkg_file_response_dataframe(MyGdeltVisualGkgFileEndpointModel, body);
    @test names(table) == vcat(GDELT_VISUAL_GKG_COLUMNS[1:10], ["RawJSON"])
    @test nrow(table) == 5
    @test metadata(table, "malformed_rows") == 0
    @test haskey(JSON.parse(first(table.RawJSON)), "responses")
end

@testset "a fresh latest-files model selects the original inventory" begin
    recycled = [build(MyGdeltLatestFilesEndpointModel, (translated = true,)) for _ in 1:100_000];
    recycled = nothing;
    GC.gc();
    models = [MyGdeltLatestFilesEndpointModel() for _ in 1:100_000];
    @test all(model -> model.translated === false, models)
    @test endswith(url(GdeltClient(), first(models)), "/lastupdate.txt")
end

@testset "a daily event ZIP with a damaged first row" begin
    rows = split(chomp(String(GdeltSDK._unzip_single(fixture("v1_events.zip")))), '\n');
    damaged = join(split(first(rows), '\t')[1:57], '\t');
    body = zip_of(["20261211.export.CSV" => join(vcat([damaged], rows), "\n")]);
    table = process_v1_events_file_response_dataframe(MyGdeltV1EventsFileEndpointModel, body);
    @test names(table) == GDELT_V1_EVENT_COLUMNS
    @test nrow(table) == length(rows)
    @test metadata(table, "malformed_rows") == 1
end

@testset "numeric and date columns preserve source values" begin
    numbers = GdeltSDK._json_lines_table("{\"n\":9007199254740993}\n{\"n\":0.5}");
    @test numbers.n[1] === Int64(9007199254740993)
    @test numbers.n[2] === 0.5
    @test_throws GdeltError process_tonechart_response_dataframe(MyGdeltDocToneChartEndpointModel,
        """{"tonechart":[{"bin":true,"count":false}]}""")
    for stamp in ["2026", "20261212013000", "20261212T013000Zjunk", "2026-02-31T01:30:00Z"]
        body = JSON.json(Dict("articles" => [Dict("seendate" => stamp)]));
        @test_throws GdeltError process_articles_response_dataframe(MyGdeltDocArticleListEndpointModel, body)
    end
end

@testset "query and inventory errors retain their messages" begin
    @test_throws GdeltError process_articles_response_dataframe(MyGdeltDocArticleListEndpointModel,
        """{"error":"bad query"}""")
    @test_throws GdeltError process_file_list_response_dataframe(MyGdeltLatestFilesEndpointModel, "<html>Busy</html>")
    @test isempty(process_articles_response_dataframe(MyGdeltDocArticleListEndpointModel, "{}"))
    @test isempty(process_file_list_response_dataframe(MyGdeltLatestFilesEndpointModel, " \n"))
end

@testset "timeline steps with optional numbers and additional fields" begin
    body = """{"timeline":[{"series":"News","data":[
        {"date":"20261212T013000Z","value":"3.5","source":"sample"},
        {"date":"20261212T014500Z","value":null},
        {"date":"20261212T020000Z","source":"sample"}]}]}""";
    table = process_timeline_response_dataframe(MyGdeltDocTimelineVolumeEndpointModel, body);
    @test isequal(table.value, [3.5, missing, missing])
    @test isequal(table.source, ["sample", missing, "sample"])
end

@testset "GeoJSON timestamps survive empty and sparse results" begin
    model = MyGdeltGkgGeoJsonEndpointModel;
    @test eltype(process_geojson_response_dataframe(model, """{"features":[]}""").urlpubtimedate) == DateTime
    body = """{"features":[{"geometry":{"coordinates":[0,1]},"properties":{}},
        {"geometry":{"coordinates":[2,3]},"properties":{"urlpubtimedate":"2026-12-12T01:30:00Z"}}]}""";
    @test isequal(process_geojson_response_dataframe(model, body).urlpubtimedate, [missing, DateTime(2026,12,12,1,30)])
end

@testset "clip galleries require a clip model" begin
    @test_throws ArgumentError process_clips_response_dataframe(MyGdeltTelevisionStationDetailsEndpointModel,
        String(fixture("tv_stationdetails.json")))
end

@testset "host aliases and HTTP timeout resolution" begin
    @test_throws ArgumentError GdeltClient(api_base_url = "https://API.GDELTPROJECT.ORG.:443", min_interval_seconds = 0.0)
    @test GdeltSDK._host_key("https://api.gdeltproject.org") == GdeltSDK._host_key("https://API.GDELTPROJECT.ORG.:443")
    @test_throws ArgumentError GdeltClient(timeout_seconds = Inf)
    @test GdeltClient(timeout_seconds = 0.1).timeout_seconds == 1
end

@testset "each redirect is paced and only the final body is published" begin
    arrivals = Float64[];
    server, base = start_server() do request
        push!(arrivals, time());
        if request.target == "/gdeltv2/lastupdate.txt"
            return HTTP.Response(302, ["Location" => "../latest"], "redirect-body");
        end
        return HTTP.Response(200, "archive-body");
    end
    try
        mktempdir() do directory
            client = GdeltClient(api_base_url = base, data_base_url = base, min_interval_seconds = 0.3);
            download(client, build(MyGdeltLatestFilesEndpointModel), directory);
            empty!(arrivals);
            path = download(client, build(MyGdeltLatestFilesEndpointModel), directory);
            @test read(path, String) == "archive-body"
            @test length(arrivals) == 2
            @test arrivals[2] - arrivals[1] >= 0.25
        end
    finally
        close(server);
    end
end

@testset "partial and empty responses leave a saved archive in place" begin
    status = Ref(206);
    server, base = start_server() do request
        if status[] == 206
            return HTTP.Response(206, ["Content-Range" => "bytes 0-2/20"], "abc");
        end
        return HTTP.Response(204);
    end
    try
        mktempdir() do directory
            model = build(MyGdeltLatestFilesEndpointModel);
            file = joinpath(directory, "lastupdate.txt");
            write(file, "complete");
            for partial in [206, 204]
                status[] = partial;
                @test_throws GdeltError download(test_client(base), model, directory)
                @test read(file, String) == "complete"
                @test readdir(directory) == ["lastupdate.txt"]
            end
            @test_throws SystemError GdeltSDK._http_get(test_client(base), base, joinpath(directory, "absent", "part"))
        end
    finally
        close(server);
    end
end

@testset "concurrent downloads own their temporary files" begin
    arrived = Channel{Int}(2);
    release = [Channel{Nothing}(1), Channel{Nothing}(1)];
    calls = Ref(0);
    server, base = start_server() do request
        calls[] += 1;
        number = calls[];
        put!(arrived, number);
        take!(release[number]);
        return HTTP.Response(200, string(number));
    end
    try
        mktempdir() do directory
            client = test_client(base);
            model = build(MyGdeltLatestFilesEndpointModel);
            first_transfer = @async download(client, model, directory);
            take!(arrived);
            second_transfer = @async download(client, model, directory);
            take!(arrived);
            @test length(readdir(directory)) == 2
            put!(release[1], nothing);
            path = fetch(first_transfer);
            @test read(path, String) == "1"
            put!(release[2], nothing);
            @test fetch(second_transfer) == path
            @test read(path, String) == "2"
            @test readdir(directory) == ["lastupdate.txt"]
        end
    finally
        close(server);
    end
end

@testset "master lists accept a line iterator and enforce the requested window" begin
    text = String(fixture("masterfilelist.txt"));
    model = build(MyGdeltMasterFileListEndpointModel);
    @test GdeltSDK._file_list_table(eachline(IOBuffer(text)), model.start, model.stop) ==
        process_file_list_response_dataframe(typeof(model), text)
    @test_throws GdeltError GdeltSDK._file_list_table(eachline(IOBuffer("<html>Busy</html>")), DateTime(2020), nothing)
end

@testset "monthly geographic files can be downloaded and query text is valid UTF-8" begin
    article = Vector{UInt8}("""{"articles":[{"seendate":"20261212T013000Z","title":"#"}]}""");
    article[findfirst(==(UInt8('#')), article)] = 0xff;
    targets = String[];
    server, base = start_server() do request
        push!(targets, request.target);
        if occursin("ggg", request.target)
            return HTTP.Response(200, fixture("ggg.json.gz"));
        end
        return HTTP.Response(200, article);
    end
    try
        client = test_client(base);
        month = build(MyGdeltGeographicGraphFileEndpointModel, (date = "201704",));
        @test_throws ArgumentError api(client, month)
        @test isempty(targets)
        mktempdir() do directory
            @test read(download(client, month, directory)) == fixture("ggg.json.gz")
        end
        table = api(client, build(MyGdeltDocArticleListEndpointModel, (query = "inflation",)));
        @test only(table.title) == "�"
    finally
        close(server);
    end
end

@testset "query counts preserve exact decimal text" begin
    for (text, expected) in [
        ("9007199254740993.0", Int64(9007199254740993)),
        ("9.007199254740993e15", Int64(9007199254740993)),
        ("9223372036854775807.00", typemax(Int64)),
        ("-92233720368547758080e-1", typemin(Int64)),
        (" +.1200E+2 ", Int64(12)), ("-0e1000000", Int64(0)),
    ]
        body = JSON.json(Dict("tonechart" => [Dict("count" => text)]));
        table = process_tonechart_response_dataframe(MyGdeltDocToneChartEndpointModel, body);
        @test only(table.count) === expected
    end
    for text in ["1.0000000000000001", "-9223372036854775809.0", "9223372036854775808.0",
        "9.0071992547409931e15", "1e-1000000", "1e99999999999999999999", ".", "e4"]
        body = JSON.json(Dict("tonechart" => [Dict("count" => text)]));
        @test_throws GdeltError process_tonechart_response_dataframe(MyGdeltDocToneChartEndpointModel, body)
    end
end

@testset "each GDELT 1.0 inventory identifies its own invalid response" begin
    checksum = "0123456789abcdef0123456789abcdef";
    name = "20130401.export.CSV.zip";
    md5_body = Ref("");
    size_body = Ref("");
    server, base = start_server() do request
        return HTTP.Response(200, endswith(request.target, "md5sums") ? md5_body[] : size_body[]);
    end
    try
        client = test_client(base);
        model = build(MyGdeltV1EventsFileListEndpointModel);
        html = "<html>Busy</html>";
        for (hashes, sizes, source) in [(html, html, "md5sums"), (html, "10 $name", "md5sums"),
            ("$checksum $name", html, "filesizes"), ("invalid $name", "10 $name", "md5sums"),
            ("$checksum $name", "-9 $name", "filesizes"),
            ("$checksum $name", "9223372036854775808 $name", "filesizes")]
            md5_body[] = hashes;
            size_body[] = sizes;
            caught = try
                api(client, model);
                nothing;
            catch exception
                exception;
            end
            @test caught isa GdeltError
            if caught isa GdeltError
                @test caught.status == 200
                @test caught.url == base * "/events/" * source
                @test occursin(source == "md5sums" ? hashes : sizes, sprint(showerror, caught))
            end
        end
        md5_body[] = " \r\n";
        size_body[] = " \t";
        @test isempty(api(client, model))
        size_body[] = "10\t$name\r\n";
        table = api(client, model);
        @test isequal(table.md5, [missing])
        @test table.size == [10]
    finally
        close(server);
    end
end
