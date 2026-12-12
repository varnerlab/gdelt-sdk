# =============================================================================
# GdeltSDK | tests of the query APIs
# =============================================================================
using GdeltSDK
using DataFrames
using Dates

import HTTP
import JSON

@testset "DOC 2.0 article list" begin

    name = MyGdeltDocArticleListEndpointModel;

    # build checks every value -
    model = build(name, (query = "inflation", timespan = "1d", maxrecords = 5, sort = "datedesc"));
    @test model.query == "inflation" && model.maxrecords == 5 && model.startdatetime === nothing
    @test_throws ArgumentError build(name, (timespan = "1d",))                             # query is required
    @test_throws ArgumentError build(name)                                                  # no data at all
    @test_throws ArgumentError build(name, (query = " ",))                                  # blank text
    @test_throws ArgumentError build(name, (query = "x", limit = 5))                        # unknown key
    @test_throws ArgumentError build(name, (query = "x", maxrecords = 251))                 # 1 to 250
    @test_throws ArgumentError build(name, (query = "x", maxrecords = 0))
    @test_throws ArgumentError build(name, (query = "x", maxrecords = "5"))                 # wrong type
    @test_throws ArgumentError build(name, (query = "x", sort = "newest"))                  # not in the list
    @test_throws ArgumentError build(name, (query = "x", timespan = "1year"))               # min, h, hours, d, days, w, weeks, m, months
    @test_throws ArgumentError build(name, (query = "x", timespan = "d"))                   # no number
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "2026121"))        # 14 digits
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "20261301000000")) # month 13
    @test_throws ArgumentError build(name, (query = "x", timespan = "1d", startdatetime = "20261201000000"))
    @test_throws ArgumentError build(name, (query = "x", startdatetime = "20261202000000", enddatetime = "20261201000000"))

    # each unit of a timespan that DOC 2.0 takes -
    for unit ∈ ["min", "h", "hours", "d", "days", "w", "weeks", "m", "months"]
        @test build(name, (query = "x", timespan = "15" * unit)).timespan == "15" * unit
    end

    # url encodes the query, sets the mode and the format, and leaves out what is not set -
    client = GdeltClient();
    @test url(client, model) == "https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=5&sort=datedesc"
    @test url(client, build(name, (query = "x",))) == "https://api.gdeltproject.org/api/v2/doc/doc?query=x&mode=artlist&format=json"

    # a field that is changed after build is checked again by url -
    model.maxrecords = 1000;
    @test_throws ArgumentError url(client, model)
    @test_throws ArgumentError url(client, name())                                          # never built
end

@testset "DOC 2.0 article list: api returns the articles" begin

    server, base_url = start_server() do request
        return HTTP.Response(200, fixture("doc_artlist.json"));
    end
    try
        model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 5));
        table = api(test_client(base_url), model);

        @test table isa DataFrame
        @test nrow(table) == 5
        @test names(table) == ["url", "url_mobile", "title", "seendate", "socialimage", "domain", "language", "sourcecountry"]
        @test eltype(table.seendate) == DateTime

        # the values are the values of the fixture -
        articles = JSON.parse(String(fixture("doc_artlist.json")))["articles"];
        @test table.url[1] == articles[1]["url"]
        @test table.title[5] == articles[5]["title"]
        @test table.seendate[1] == DateTime(articles[1]["seendate"], dateformat"yyyymmddTHHMMSSZ")

        # a handler of the caller replaces the default handler -
        count_articles(model_type::Type, body::String) = length(JSON.parse(body)["articles"]);
        @test api(test_client(base_url), model; handler = count_articles) == 5
    finally
        close(server);
    end
end

@testset "DOC 2.0 article list: the query reaches the server unchanged" begin

    targets = String[];
    server, base_url = start_server() do request
        push!(targets, request.target);
        return HTTP.Response(200, fixture("doc_empty.json"));
    end
    try
        query = "\"federal reserve\" sourcecountry:US café";
        api(test_client(base_url), build(MyGdeltDocArticleListEndpointModel, (query = query,)));

        parameters = HTTP.queryparams(HTTP.URI(targets[1]));
        @test parameters["query"] == query
        @test parameters["mode"] == "artlist"
        @test parameters["format"] == "json"
    finally
        close(server);
    end
end

@testset "DOC 2.0 article list: no matches, and an error sent with HTTP 200" begin

    answer = Ref(fixture("doc_empty.json"));
    server, base_url = start_server() do request
        return HTTP.Response(200, answer[]);
    end
    try
        model = build(MyGdeltDocArticleListEndpointModel, (query = "zzzqqqxxxyyy",));

        # GDELT answers {} when nothing matches: a table with no rows, and the same columns -
        table = api(test_client(base_url), model);
        @test nrow(table) == 0
        @test names(table) == ["url", "url_mobile", "title", "seendate", "socialimage", "domain", "language", "sourcecountry"]
        @test eltype(table.seendate) == DateTime

        # GDELT sends some errors as plain text with HTTP 200: a GdeltError that holds the text -
        answer[] = fixture("doc_error.txt");
        failure = try
            api(test_client(base_url), model);
        catch exception
            exception
        end
        @test failure isa GdeltError
        @test failure.status == 200
        @test startswith(failure.url, base_url * "/api/v2/doc/doc?query=")
        @test occursin(first(strip(String(fixture("doc_error.txt"))), 20), failure.message)
    finally
        close(server);
    end
end

# the other modes of DOC 2.0: the model, the mode that its url sets, and the
# group of fields that the model takes beyond the query and the search window -
#   :list      maxrecords and sort
#   :timeline  timelinesmooth
#   :plain     no other field
const DOC_MODES = [
    (model = MyGdeltDocImageCollageEndpointModel, mode = "imagecollage", group = :list),
    (model = MyGdeltDocImageCollageInfoEndpointModel, mode = "imagecollageinfo", group = :list),
    (model = MyGdeltDocImageCollageShareEndpointModel, mode = "imagecollageshare", group = :list),
    (model = MyGdeltDocTimelineVolumeEndpointModel, mode = "timelinevol", group = :timeline),
    (model = MyGdeltDocTimelineVolumeRawEndpointModel, mode = "timelinevolraw", group = :timeline),
    (model = MyGdeltDocTimelineVolumeInfoEndpointModel, mode = "timelinevolinfo", group = :timeline),
    (model = MyGdeltDocTimelineToneEndpointModel, mode = "timelinetone", group = :timeline),
    (model = MyGdeltDocTimelineLanguageEndpointModel, mode = "timelinelang", group = :timeline),
    (model = MyGdeltDocTimelineSourceCountryEndpointModel, mode = "timelinesourcecountry", group = :timeline),
    (model = MyGdeltDocToneChartEndpointModel, mode = "tonechart", group = :plain),
    (model = MyGdeltDocWordCloudImageTagsEndpointModel, mode = "wordcloudimagetags", group = :plain),
    (model = MyGdeltDocWordCloudImageWebTagsEndpointModel, mode = "wordcloudimagewebtags", group = :plain),
];

@testset "DOC 2.0: build and url of every other mode" begin

    client = GdeltClient();
    address = "https://api.gdeltproject.org/api/v2/doc/doc";

    @testset "$(row.mode)" for row ∈ DOC_MODES

        name = row.model;

        # the query alone is enough, and url sets the mode and the format -
        model = build(name, (query = "inflation",));
        @test model.query == "inflation"
        @test url(client, model) == address * "?query=inflation&mode=$(row.mode)&format=json"

        # the search window -
        windowed = build(name, (query = "x", startdatetime = "20261201000000", enddatetime = "20261202000000"));
        @test url(client, windowed) == address * "?query=x&mode=$(row.mode)&format=json&startdatetime=20261201000000&enddatetime=20261202000000"
        @test url(client, build(name, (query = "x", timespan = "6h"))) == address * "?query=x&mode=$(row.mode)&format=json&timespan=6h"

        # what every mode refuses -
        @test_throws ArgumentError build(name)                                            # query is required
        @test_throws ArgumentError build(name, (query = "x", limit = 5))                  # unknown key
        @test_throws ArgumentError build(name, (query = "x", timespan = "1year"))         # not a DOC 2.0 unit
        @test_throws ArgumentError build(name, (query = "x", timespan = "1d", enddatetime = "20261201000000"))
        @test_throws ArgumentError url(client, name())                                    # never built

        # the fields of the group of the mode, and the fields of the other groups -
        if (row.group == :list)
            listed = build(name, (query = "x", maxrecords = 5, sort = "dateasc"));
            @test url(client, listed) == address * "?query=x&mode=$(row.mode)&format=json&maxrecords=5&sort=dateasc"
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 251))
            @test_throws ArgumentError build(name, (query = "x", sort = "newest"))
            @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 5))
        elseif (row.group == :timeline)
            smoothed = build(name, (query = "x", timelinesmooth = 5));
            @test url(client, smoothed) == address * "?query=x&mode=$(row.mode)&format=json&timelinesmooth=5"
            @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 31))
            @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 0))
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 5))
        else
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 5))
            @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 5))
        end
    end
end

"""
    fixture_rows(parsed::AbstractDict) -> Int

The number of rows that the table of a query API answer has, counted from the
parsed JSON of a fixture: the number of time steps over every series for a
timeline, and otherwise the number of entries of the one list in the answer.
"""
function fixture_rows(parsed::AbstractDict)::Int

    if (haskey(parsed, "timeline") == true)
        count = 0;
        for series ∈ parsed["timeline"]
            count += length(series["data"]);
        end
        return count;
    end

    for (key, value) ∈ parsed
        if (isa(value, AbstractVector) == true)
            return length(value);
        end
    end

    return 0;
end

"""
    mode_server(fixtures::Dict{String,String}, empty::Ref{Bool}) -> Tuple{HTTP.Server,String}

Start a local server that answers a query API request with the fixture of the
`mode` that the request names, or with `{}` while `empty[]` is `true`.
"""
function mode_server(fixtures::Dict{String,String}, empty::Ref{Bool})::Tuple{HTTP.Server,String}

    function respond(request::HTTP.Request)::HTTP.Response
        if (empty[] == true)
            return HTTP.Response(200, "{}");
        end
        mode = HTTP.queryparams(HTTP.URI(request.target))["mode"];
        return HTTP.Response(200, fixture(fixtures[mode]));
    end

    return start_server(respond);
end

# the table of each of the other modes of DOC 2.0: the fixture, and the columns
# of the table, read from the fixture -
const DOC_TABLES = [
    (model = MyGdeltDocImageCollageShareEndpointModel, mode = "imagecollageshare", fixture = "doc_imagecollageshare.json",
        columns = ["imageurl", "sourcearticleurl"]),
    (model = MyGdeltDocToneChartEndpointModel, mode = "tonechart", fixture = "doc_tonechart.json",
        columns = ["bin", "count", "toparts"]),
];

@testset "DOC 2.0: api returns the table of every other mode" begin

    fixtures = Dict{String,String}();
    for row ∈ DOC_TABLES
        fixtures[row.mode] = row.fixture;
    end

    empty = Ref(false);
    server, base_url = mode_server(fixtures, empty);
    try
        @testset "$(row.mode)" for row ∈ DOC_TABLES

            model = build(row.model, (query = "inflation",));
            parsed = JSON.parse(String(fixture(row.fixture)));

            # the rows of the fixture, under the columns of the mode -
            empty[] = false;
            table = api(test_client(base_url), model);
            @test table isa DataFrame
            @test names(table) == row.columns
            @test nrow(table) == fixture_rows(parsed)

            # GDELT answers {} when nothing matches: no rows, and the same columns of the same types -
            empty[] = true;
            nothing_found = api(test_client(base_url), model);
            @test nrow(nothing_found) == 0
            @test names(nothing_found) == row.columns
            @test eltype.(eachcol(nothing_found)) == eltype.(eachcol(table))
        end
    finally
        close(server);
    end
end

@testset "DOC 2.0: the values of a tone chart and of a list of images" begin

    fixtures = Dict("tonechart" => "doc_tonechart.json", "imagecollageshare" => "doc_imagecollageshare.json");
    server, base_url = mode_server(fixtures, Ref(false));
    try
        # the tone chart: one row per tone bin, and the top articles of a bin stay a list -
        bins = JSON.parse(String(fixture("doc_tonechart.json")))["tonechart"];
        chart = api(test_client(base_url), build(MyGdeltDocToneChartEndpointModel, (query = "inflation",)));
        @test eltype(chart.bin) == Int64
        @test eltype(chart.count) == Int64
        @test chart.bin[1] == bins[1]["bin"]
        @test chart.count[1] == bins[1]["count"]
        @test length(chart.toparts[1]) == length(bins[1]["toparts"])
        @test chart.toparts[1][1]["url"] == bins[1]["toparts"][1]["url"]

        # the images that the articles name for social media -
        images = JSON.parse(String(fixture("doc_imagecollageshare.json")))["imagecollage"];
        shared = api(test_client(base_url), build(MyGdeltDocImageCollageShareEndpointModel, (query = "inflation",)));
        @test shared.imageurl[1] == images[1]["imageurl"]
        @test shared.sourcearticleurl[5] == images[5]["sourcearticleurl"]
    finally
        close(server);
    end
end

@testset "a timeline and a word cloud, from the answers of the TV 2.0 API" begin

    # a timeline: one row per series and time step -
    body = String(fixture("tv_timelinevol.json"));
    parsed = JSON.parse(body);
    timeline = process_timeline_response_dataframe(MyGdeltDocTimelineVolumeEndpointModel, body);
    @test names(timeline) == ["series", "date", "value"]
    @test nrow(timeline) == fixture_rows(parsed)
    @test eltype(timeline.date) == DateTime
    @test eltype(timeline.value) == Float64
    @test timeline.series[1] == parsed["timeline"][1]["series"]
    @test timeline.date[2] == DateTime(parsed["timeline"][1]["data"][2]["date"], dateformat"yyyymmddTHHMMSSZ")
    @test timeline.value[2] == parsed["timeline"][1]["data"][2]["value"]

    # what GDELT says about the query is in the metadata of the table -
    @test metadata(timeline, "title") == parsed["query_details"]["title"]
    @test metadata(timeline, "date_resolution") == parsed["query_details"]["date_resolution"]

    # the two timelines whose time steps hold more: the same rows, and one more column -
    raw = process_timeline_raw_response_dataframe(MyGdeltDocTimelineVolumeRawEndpointModel, "{}");
    @test names(raw) == ["series", "date", "value", "norm"]
    @test eltype(raw.norm) == Float64
    info = process_timeline_info_response_dataframe(MyGdeltDocTimelineVolumeInfoEndpointModel, "{}");
    @test names(info) == ["series", "date", "value", "toparts"]

    # a word cloud: one row per word -
    cloud_body = String(fixture("tv_wordcloud.json"));
    words = JSON.parse(cloud_body)["wordcloud"];
    cloud = process_wordcloud_response_dataframe(MyGdeltDocWordCloudImageTagsEndpointModel, cloud_body);
    @test names(cloud) == ["label", "count"]
    @test nrow(cloud) == length(words)
    @test cloud.label[1] == words[1]["label"]
    @test cloud.count[1] == words[1]["count"]
    @test eltype(cloud.count) == Float64
end

@testset "an answer whose form GDELT changed" begin

    model = MyGdeltDocToneChartEndpointModel;

    # a number that is missing, and a number that is text -
    @test_throws GdeltError process_tonechart_response_dataframe(model, "{\"tonechart\": [{\"bin\": 1}]}")
    @test_throws GdeltError process_tonechart_response_dataframe(model, "{\"tonechart\": [{\"bin\": \"low\", \"count\": 2}]}")

    # a list that is not a list, and an entry that is not an object -
    @test_throws GdeltError process_tonechart_response_dataframe(model, "{\"tonechart\": 5}")
    @test_throws GdeltError process_tonechart_response_dataframe(model, "{\"tonechart\": [5]}")

    # a time that is not a time -
    @test_throws GdeltError process_articles_response_dataframe(MyGdeltDocArticleListEndpointModel,
        "{\"articles\": [{\"url\": \"u\", \"seendate\": \"yesterday\"}]}")

    # a JSON list where a JSON object is expected -
    @test_throws GdeltError process_articles_response_dataframe(MyGdeltDocArticleListEndpointModel, "[1, 2]")
end
