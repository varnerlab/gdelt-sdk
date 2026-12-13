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

# the fixture that answers a request: the folder that the address starts with,
# the text that the address ends with, and the name of the fixture -
const FILE_FIXTURES = [
    ("/gdeltv2/", "lastupdate.txt", "lastupdate.txt"),
    ("/gdeltv2/", "lastupdate-translation.txt", "lastupdate-translation.txt"),
    ("/gdeltv2/", "masterfilelist.txt", "masterfilelist.txt"),
    ("/gdeltv2/", ".export.CSV.zip", "v2_events.zip"),
    ("/gdeltv2/", ".mentions.CSV.zip", "v2_mentions.zip"),
    ("/gdeltv2/", ".gkg.csv.zip", "v2_gkg.zip"),
    ("/events/", "md5sums", "v1_events_md5sums.txt"),
    ("/events/", "filesizes", "v1_events_filesizes.txt"),
    ("/events/", "1979.zip", "v1_events_1979.zip"),
    ("/events/", ".export.CSV.zip", "v1_events.zip"),
    ("/gkg/", "md5sums", "v1_gkg_md5sums.txt"),
    ("/gkg/", "filesizes", "v1_gkg_filesizes.txt"),
    ("/gkg/", ".gkgcounts.csv.zip", "v1_gkgcounts.zip"),
    ("/gkg/", ".gkg.csv.zip", "v1_gkg.zip"),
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

        for (folder, ending, name) ∈ FILE_FIXTURES
            if (startswith(request.target, folder) == true && endswith(request.target, ending) == true)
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

@testset "GDELT 1.0: the two lists of a feed, joined on the name of the file" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);

        # the events: the md5sums list and the filesizes list, as one table -
        events_model = build(MyGdeltV1EventsFileListEndpointModel);
        @test url(client, events_model) == base_url * "/events/md5sums"
        files = api(client, events_model);
        @test seen == ["/events/md5sums", "/events/filesizes"]
        @test names(files) == ["time", "url", "name", "size", "md5"]
        @test nrow(files) == 20

        # the first lines of the fixture: the file of all years, and the file of 1979 -
        @test files.name[1] == "GDELT.MASTERREDUCEDV2.1979-2013.zip"
        @test files.url[1] == base_url * "/events/GDELT.MASTERREDUCEDV2.1979-2013.zip"
        @test files.time[1] == DateTime(1979, 1, 1)
        @test files.size[1] == 1088704384
        @test files.md5[1] == "f6fcb7e955e35f93c9dae427c07b545d"
        @test files.name[2] == "1979.zip"
        @test files.time[2] == DateTime(1979, 1, 1)
        @test files.size[2] == 14276482

        # the last line of the fixture: the file of one day -
        @test files.name[20] == "20261211.export.CSV.zip"
        @test files.time[20] == DateTime(2026, 12, 11)
        @test files.md5[20] == "8e3605be4066108bbd1448fafbb01f5e"
        @test count(ismissing, files.size) == 0
        @test count(ismissing, files.md5) == 0

        # the GKG -
        gkg_model = build(MyGdeltV1GkgFileListEndpointModel);
        @test url(client, gkg_model) == base_url * "/gkg/md5sums"
        gkg_files = api(client, gkg_model);
        @test nrow(gkg_files) == 20
        @test gkg_files.name[1] == "20130401.gkgcounts.csv.zip"
        @test gkg_files.size[1] == 262572
        @test gkg_files.time[1] == DateTime(2013, 4, 1)
        @test gkg_files.url[2] == base_url * "/gkg/20130401.gkg.csv.zip"

        # neither model takes a key -
        @test_throws ArgumentError build(MyGdeltV1EventsFileListEndpointModel, (translated = true,))
        @test_throws ArgumentError build(MyGdeltV1GkgFileListEndpointModel, (date = "20261211",))
    finally
        close(server);
    end
end

@testset "GDELT 1.0: a file that one of the two lists leaves out" begin

    # the second file is named twice by the list of hashes, as GDELT's GKG list does -
    first_hash = repeat("a", 32);
    second_hash = repeat("b", 32);
    md5_text = "$first_hash  20130401.export.CSV.zip\n$second_hash  20130402.export.CSV.zip\n$second_hash  20130402.export.CSV.zip\n";
    size_text = "100 20130401.export.CSV.zip\n300 20130403.export.CSV.zip\n";
    server, base = start_server() do request
        return HTTP.Response(200, endswith(request.target, "md5sums") ? md5_text : size_text);
    end
    files = try
        api(test_client(base), build(MyGdeltV1EventsFileListEndpointModel));
    finally
        close(server);
    end

    @test files.name == ["20130401.export.CSV.zip", "20130402.export.CSV.zip", "20130403.export.CSV.zip"]
    @test files.url[3] == base * "/events/20130403.export.CSV.zip"
    @test files.size[1] == 100 && files.md5[1] == first_hash
    @test ismissing(files.size[2]) == true && files.md5[2] == second_hash
    @test files.size[3] == 300 && ismissing(files.md5[3]) == true
end

@testset "GDELT 1.0: the events files" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);
        name = MyGdeltV1EventsFileEndpointModel;

        # the file of a day has 58 columns -
        day_model = build(name, (name = "20261211",));
        @test url(client, day_model) == base_url * "/events/20261211.export.CSV.zip"
        day = api(client, day_model);
        @test names(day) == GDELT_V1_EVENT_COLUMNS
        @test length(GDELT_V1_EVENT_COLUMNS) == 58
        @test last(GDELT_V1_EVENT_COLUMNS) == "SOURCEURL"
        @test nrow(day) == 5
        @test eltype(day.GoldsteinScale) == Union{Missing,Float64}
        @test eltype(day.EventCode) == String

        # the file of a year, and of a month, has the first 57: it has no SOURCEURL -
        year_model = build(name, (name = "1979",));
        @test url(client, year_model) == base_url * "/events/1979.zip"
        year = api(client, year_model);
        @test names(year) == GDELT_V1_EVENT_COLUMNS[1:57]
        @test nrow(year) == 5
        @test metadata(year, "malformed_rows") == 0
        @test eltype(year.GLOBALEVENTID) == Union{Missing,Int64}
        @test endswith(url(client, build(name, (name = "200603",))), "/events/200603.zip")

        # the file of all years is 1.1 GB: download saves it, and api refuses it -
        seen_before = length(seen);
        master = build(name, (name = "GDELT.MASTERREDUCEDV2.1979-2013",));
        @test endswith(url(client, master), "/events/GDELT.MASTERREDUCEDV2.1979-2013.zip")
        failure = try
            api(client, master);
        catch exception
            exception
        end
        @test failure isa ArgumentError
        @test occursin("download", failure.msg)
        @test length(seen) == seen_before                       # no request was sent

        # a name is a day, a month, a year, or the name of the file of all years -
        @test_throws ArgumentError build(name)
        @test_throws ArgumentError build(name, (name = "2026121",))       # 7 digits
        @test_throws ArgumentError build(name, (name = "20261332",))      # month 13
        @test_throws ArgumentError build(name, (name = "202613",))        # month 13
        @test_throws ArgumentError build(name, (name = "20261211.export.CSV.zip",))
        @test_throws ArgumentError build(name, (name = "",))
        @test_throws ArgumentError build(name, (name = "20261211", date = "20261211"))
    finally
        close(server);
    end
end

@testset "GDELT 1.0: the GKG files, which start with a header row" begin

    seen = String[];
    server, base_url = file_server(seen);
    try
        client = test_client(base_url);

        gkg_model = build(MyGdeltV1GkgFileEndpointModel, (date = "20261211",));
        @test url(client, gkg_model) == base_url * "/gkg/20261211.gkg.csv.zip"
        gkg = api(client, gkg_model);
        @test names(gkg) == GDELT_V1_GKG_COLUMNS
        @test length(GDELT_V1_GKG_COLUMNS) == 11
        @test nrow(gkg) == 5                                     # the header row is not a row of the table
        @test eltype(gkg.NUMARTS) == Union{Missing,Int64}
        @test gkg.DATE[1] == 20261211
        @test eltype(gkg.THEMES) == String

        counts_model = build(MyGdeltV1GkgCountsFileEndpointModel, (date = "20261211",));
        @test url(client, counts_model) == base_url * "/gkg/20261211.gkgcounts.csv.zip"
        counts = api(client, counts_model);
        @test names(counts) == GDELT_V1_GKG_COUNT_COLUMNS
        @test length(GDELT_V1_GKG_COUNT_COLUMNS) == 15
        @test nrow(counts) == 5
        @test eltype(counts.GEO_LAT) == Union{Missing,Float64}
        @test counts.COUNTTYPE[1] == "CRISISLEX_CRISISLEXREC"
        @test counts.NUMBER[1] == 100

        # a date is 8 digits that name a real day -
        for name ∈ [MyGdeltV1GkgFileEndpointModel, MyGdeltV1GkgCountsFileEndpointModel]
            @test_throws ArgumentError build(name)
            @test_throws ArgumentError build(name, (date = "202612",))
            @test_throws ArgumentError build(name, (date = "20261232",))
            @test_throws ArgumentError build(name, (date = "20261211", translated = true))
        end

        # a file whose first row is not the header row that the package knows -
        odd = zip_of(["20261211.gkg.csv" => "DATE\tNUMARTS\tSOMETHING\n20261211\t1\tx\n"]);
        @test_throws GdeltError process_v1_gkg_file_response_dataframe(MyGdeltV1GkgFileEndpointModel, odd)
    finally
        close(server);
    end
end
