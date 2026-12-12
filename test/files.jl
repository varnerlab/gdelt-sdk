# =============================================================================
# GdeltSDK | tests of the file feeds
# =============================================================================
# The file lists and the files of data.gdeltproject.org. A local server answers
# each request with a fixture, chosen by the last part of the address.
# =============================================================================
using GdeltSDK
using DataFrames
using Dates

import HTTP

# the fixture that answers a request whose address ends with the key -
const FILE_FIXTURES = [
    "lastupdate.txt" => "lastupdate.txt",
    "lastupdate-translation.txt" => "lastupdate-translation.txt",
    "masterfilelist.txt" => "masterfilelist.txt",
    ".export.CSV.zip" => "v2_events.zip",
    ".mentions.CSV.zip" => "v2_mentions.zip",
    ".gkg.csv.zip" => "v2_gkg.zip",
];

"""
    file_server(seen::Vector{String}) -> Tuple{HTTP.Server,String}

Start a local server that answers a request for a GDELT file with the fixture
of that file, and any other request with HTTP `404`. The server adds the target
of each request to `seen`.
"""
function file_server(seen::Vector{String})::Tuple{HTTP.Server,String}

    function respond(request::HTTP.Request)::HTTP.Response
        push!(seen, request.target);

        # a stamp of the year 2020 has no file -
        if (occursin("/2020", request.target) == true)
            return HTTP.Response(404, "no such file");
        end

        for (ending, name) ∈ FILE_FIXTURES
            if (endswith(request.target, ending) == true)
                return HTTP.Response(200, fixture(name));
            end
        end
        return HTTP.Response(404, "no such file");
    end

    return start_server(respond);
end

@testset "GDELT 2.0: the latest files" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);
        model = build(MyGdeltLatestFilesEndpointModel);
        @test model.translated == false
        @test url(client, model) == base_url * "/gdeltv2/lastupdate.txt"
        @test endswith(url(client, build(MyGdeltLatestFilesEndpointModel, (translated = true,))), "/gdeltv2/lastupdate-translation.txt")
        @test_throws ArgumentError build(MyGdeltLatestFilesEndpointModel, (translated = "yes",))
        @test_throws ArgumentError build(MyGdeltLatestFilesEndpointModel, (stamp = "20261212124500",))

        table = api(client, model);
        lines = split(String(fixture("lastupdate.txt")), '\n'; keepempty = false);
        @test nrow(table) == 3
        @test names(table) == ["time", "url", "name", "size", "md5"]
        @test endswith(table.name[3], ".gkg.csv.zip")
        @test table.size[3] == parse(Int64, split(lines[3], ' ')[1])
        @test table.md5[1] == split(lines[1], ' ')[2]
        @test table.url[2] == split(lines[2], ' ')[3]
        @test eltype(table.time) == DateTime
        @test table.time[1] == DateTime(first(table.name[1], 14), dateformat"yyyymmddHHMMSS")
    finally
        close(server);
    end
end

@testset "GDELT 2.0: the master file list, with a window" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);
        name = MyGdeltMasterFileListEndpointModel;
        @test url(client, build(name)) == base_url * "/gdeltv2/masterfilelist.txt"
        @test endswith(url(client, build(name, (translated = true,))), "/gdeltv2/masterfilelist-translation.txt")

        # the fixture holds 10 lines of February 2015 and 10 lines of 2026-12-12 -
        @test nrow(api(client, build(name))) == 20
        recent = api(client, build(name, (start = DateTime(2026, 12, 12), stop = DateTime(2026, 12, 13))));
        @test nrow(recent) == 10
        @test names(recent) == ["time", "url", "name", "size", "md5"]
        @test minimum(recent.time) >= DateTime(2026, 12, 12)
        @test nrow(api(client, build(name, (start = DateTime(2026, 1, 1),)))) == 10
        @test nrow(api(client, build(name, (stop = DateTime(2015, 12, 31),)))) == 10
        @test nrow(api(client, build(name, (start = DateTime(2020, 1, 1), stop = DateTime(2020, 12, 31))))) == 0

        # the two ends of the window are in the window -
        edge = DateTime(2015, 2, 18, 23, 15);
        @test nrow(api(client, build(name, (start = edge, stop = edge)))) == 3

        @test_throws ArgumentError build(name, (start = DateTime(2026, 2, 1), stop = DateTime(2026, 1, 1)))
        @test_throws ArgumentError build(name, (start = "20260101000000",))     # a DateTime, not text
    finally
        close(server);
    end
end

@testset "GDELT 2.0: the events, mentions, and GKG files" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);
        stamp = "20261212141500";

        events_model = build(MyGdeltEventsFileEndpointModel, (stamp = stamp,));
        @test url(client, events_model) == base_url * "/gdeltv2/20261212141500.export.CSV.zip"
        @test endswith(url(client, build(MyGdeltEventsFileEndpointModel, (stamp = stamp, translated = true))), "/gdeltv2/20261212141500.translation.export.CSV.zip")
        events = api(client, events_model);
        @test names(events) == GDELT_EVENT_COLUMNS
        @test length(GDELT_EVENT_COLUMNS) == 61
        @test nrow(events) == 5
        @test eltype(events.GoldsteinScale) == Union{Missing,Float64}
        @test eltype(events.GLOBALEVENTID) == Union{Missing,Int64}
        @test eltype(events.EventCode) == String                  # a CAMEO code keeps its leading zero
        @test eltype(events.SOURCEURL) == String
        @test metadata(events, "malformed_rows") == 0

        mentions_model = build(MyGdeltMentionsFileEndpointModel, (stamp = stamp,));
        @test url(client, mentions_model) == base_url * "/gdeltv2/20261212141500.mentions.CSV.zip"
        @test endswith(url(client, build(MyGdeltMentionsFileEndpointModel, (stamp = stamp, translated = true))), "/gdeltv2/20261212141500.translation.mentions.CSV.zip")
        mentions = api(client, mentions_model);
        @test names(mentions) == GDELT_MENTION_COLUMNS
        @test length(GDELT_MENTION_COLUMNS) == 16
        @test nrow(mentions) == 5
        @test eltype(mentions.MentionDocTone) == Union{Missing,Float64}
        @test eltype(mentions.Confidence) == Union{Missing,Int64}

        gkg_model = build(MyGdeltGkgFileEndpointModel, (stamp = stamp,));
        @test url(client, gkg_model) == base_url * "/gdeltv2/20261212141500.gkg.csv.zip"
        @test endswith(url(client, build(MyGdeltGkgFileEndpointModel, (stamp = stamp, translated = true))), "/gdeltv2/20261212141500.translation.gkg.csv.zip")
        gkg = api(client, gkg_model);
        @test names(gkg) == GDELT_GKG_COLUMNS
        @test length(GDELT_GKG_COLUMNS) == 27
        @test eltype(gkg.V2Themes) == String                      # a delimited list stays text
        @test startswith(gkg.GKGRECORDID[1], stamp)

        # a stamp is 14 digits that name a real time -
        for name ∈ [MyGdeltEventsFileEndpointModel, MyGdeltMentionsFileEndpointModel, MyGdeltGkgFileEndpointModel]
            @test_throws ArgumentError build(name)                                   # the stamp is required
            @test_throws ArgumentError build(name, (stamp = "2026121214",))
            @test_throws ArgumentError build(name, (stamp = "20261312141500",))      # month 13
            @test_throws ArgumentError build(name, (stamp = stamp, limit = 5))
            @test_throws ArgumentError url(client, name())
        end
    finally
        close(server);
    end
end

@testset "GDELT 2.0: a damaged row of a file" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        # the GKG fixture holds 5 rows of GDELT, a row that lacks its last column,
        # and a row with two bytes that are not valid UTF-8 -
        gkg = api(test_client(base_url), build(MyGdeltGkgFileEndpointModel, (stamp = "20261212141500",)));
        @test nrow(gkg) == 6
        @test metadata(gkg, "malformed_rows") == 1
        @test occursin('�', gkg.DocumentIdentifier[6])
        @test isvalid(gkg.DocumentIdentifier[6]) == true
        @test occursin('�', gkg.DocumentIdentifier[1]) == false
    finally
        close(server);
    end
end

@testset "GDELT 2.0: a stamp with no file" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        model = build(MyGdeltGkgFileEndpointModel, (stamp = "20200101000000",));
        failure = try
            api(test_client(base_url), model);
        catch exception
            exception
        end

        # a 404 is not retried: GDELT has no file for a quarter hour that it skipped -
        @test failure isa GdeltError
        @test failure.status == 404
        @test endswith(failure.url, "20200101000000.gkg.csv.zip")
        @test length(seen) == 1
    finally
        close(server);
    end
end

@testset "GDELT 2.0: download saves the file" begin

    seen = String[];
    server, base_url = file_server(seen);
    directory = mktempdir();
    try
        client = test_client(base_url);

        # a file -
        path = download(client, build(MyGdeltGkgFileEndpointModel, (stamp = "20261212124500",)), directory);
        @test path == joinpath(directory, "20261212124500.gkg.csv.zip")
        @test read(path) == fixture("v2_gkg.zip")

        # a file list -
        list_path = download(client, build(MyGdeltLatestFilesEndpointModel), directory);
        @test list_path == joinpath(directory, "lastupdate.txt")
        @test read(list_path) == fixture("lastupdate.txt")

        # a second download replaces the file -
        @test download(client, build(MyGdeltLatestFilesEndpointModel), directory) == list_path
        @test read(list_path) == fixture("lastupdate.txt")

        # a file that GDELT does not have: an error, and nothing saved -
        missing_model = build(MyGdeltGkgFileEndpointModel, (stamp = "20200101000000",));
        failure = try
            download(client, missing_model, directory);
        catch exception
            exception
        end
        @test failure isa GdeltError
        @test failure.status == 404
        @test failure.message == "no such file"
        @test sort(readdir(directory)) == ["20261212124500.gkg.csv.zip", "lastupdate.txt"]

        # the folder is made when it does not exist -
        nested = joinpath(directory, "a", "b");
        @test isfile(download(client, build(MyGdeltLatestFilesEndpointModel), nested)) == true
    finally
        close(server);
        rm(directory; recursive = true, force = true);
    end
end

@testset "GDELT 2.0: a download that fails once is tried again" begin

    # the server answers 500 to the first request, and the file to the second -
    requests = Ref(0);
    server, base_url = start_server() do request
        requests[] += 1;
        if (requests[] == 1)
            return HTTP.Response(500, "try again");
        end
        return HTTP.Response(200, fixture("v2_events.zip"));
    end
    directory = mktempdir();
    try
        model = build(MyGdeltEventsFileEndpointModel, (stamp = "20261212141500",));
        path = quietly() do
            return download(test_client(base_url), model, directory);
        end

        # the saved file holds the file, and nothing of the failed answer -
        @test requests[] == 2
        @test read(path) == fixture("v2_events.zip")
        @test readdir(directory) == ["20261212141500.export.CSV.zip"]
    finally
        close(server);
        rm(directory; recursive = true, force = true);
    end
end
