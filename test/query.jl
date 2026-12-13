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
    @test_throws ArgumentError build(name, (query = "news", limit = 5))                        # unknown key
    @test_throws ArgumentError build(name, (query = "news", maxrecords = 251))                 # 1 to 250
    @test_throws ArgumentError build(name, (query = "news", maxrecords = 0))
    @test_throws ArgumentError build(name, (query = "news", maxrecords = "5"))                 # wrong type
    @test_throws ArgumentError build(name, (query = "news", sort = "newest"))                  # not in the list
    @test_throws ArgumentError build(name, (query = "news", timespan = "1year"))               # min, h, hours, d, days, w, weeks, m, months
    @test_throws ArgumentError build(name, (query = "news", timespan = "d"))                   # no number
    @test_throws ArgumentError build(name, (query = "news", startdatetime = "2026121"))        # 14 digits
    @test_throws ArgumentError build(name, (query = "news", startdatetime = "20261301000000")) # month 13
    @test_throws ArgumentError build(name, (query = "news", timespan = "1d", startdatetime = "20261201000000"))
    @test_throws ArgumentError build(name, (query = "news", startdatetime = "20261202000000", enddatetime = "20261201000000"))

    # each unit of a timespan that DOC 2.0 takes -
    for unit ∈ ["min", "h", "hours", "d", "days", "w", "weeks", "m", "months"]
        @test build(name, (query = "news", timespan = "15" * unit)).timespan == "15" * unit
    end

    # url encodes the query, sets the mode and the format, and leaves out what is not set -
    client = GdeltClient();
    @test url(client, model) == "https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=5&sort=datedesc"
    @test url(client, build(name, (query = "news",))) == "https://api.gdeltproject.org/api/v2/doc/doc?query=news&mode=artlist&format=json"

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
        windowed = build(name, (query = "news", startdatetime = "20261201000000", enddatetime = "20261202000000"));
        @test url(client, windowed) == address * "?query=news&mode=$(row.mode)&format=json&startdatetime=20261201000000&enddatetime=20261202000000"
        @test url(client, build(name, (query = "news", timespan = "6h"))) == address * "?query=news&mode=$(row.mode)&format=json&timespan=6h"

        # what every mode refuses -
        @test_throws ArgumentError build(name)                                            # query is required
        @test_throws ArgumentError build(name, (query = "news", limit = 5))                  # unknown key
        @test_throws ArgumentError build(name, (query = "news", timespan = "1year"))         # not a DOC 2.0 unit
        @test_throws ArgumentError build(name, (query = "news", timespan = "1d", enddatetime = "20261201000000"))
        @test_throws ArgumentError url(client, name())                                    # never built

        # the fields of the group of the mode, and the fields of the other groups -
        if (row.group == :list)
            listed = build(name, (query = "news", maxrecords = 5, sort = "dateasc"));
            @test url(client, listed) == address * "?query=news&mode=$(row.mode)&format=json&maxrecords=5&sort=dateasc"
            @test_throws ArgumentError build(name, (query = "news", maxrecords = 251))
            @test_throws ArgumentError build(name, (query = "news", sort = "newest"))
            @test_throws ArgumentError build(name, (query = "news", timelinesmooth = 5))
        elseif (row.group == :timeline)
            smoothed = build(name, (query = "news", timelinesmooth = 5));
            @test url(client, smoothed) == address * "?query=news&mode=$(row.mode)&format=json&timelinesmooth=5"
            @test_throws ArgumentError build(name, (query = "news", timelinesmooth = 31))
            @test_throws ArgumentError build(name, (query = "news", timelinesmooth = 0))
            @test_throws ArgumentError build(name, (query = "news", maxrecords = 5))
        else
            @test_throws ArgumentError build(name, (query = "news", maxrecords = 5))
            @test_throws ArgumentError build(name, (query = "news", timelinesmooth = 5))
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
    (model = MyGdeltDocImageCollageEndpointModel, mode = "imagecollage", fixture = "doc_imagecollage.json",
        columns = ["imageurl", "sourcearticleurl"]),
    (model = MyGdeltDocImageCollageInfoEndpointModel, mode = "imagecollageinfo", fixture = "doc_imagecollageinfo.json",
        columns = ["imageurl", "sourcearticleurl"]),
    (model = MyGdeltDocImageCollageShareEndpointModel, mode = "imagecollageshare", fixture = "doc_imagecollageshare.json",
        columns = ["imageurl", "sourcearticleurl"]),
    (model = MyGdeltDocTimelineVolumeEndpointModel, mode = "timelinevol", fixture = "doc_timelinevol.json",
        columns = ["series", "date", "value"]),
    (model = MyGdeltDocTimelineVolumeRawEndpointModel, mode = "timelinevolraw", fixture = "doc_timelinevolraw.json",
        columns = ["series", "date", "value", "norm"]),
    (model = MyGdeltDocTimelineVolumeInfoEndpointModel, mode = "timelinevolinfo", fixture = "doc_timelinevolinfo.json",
        columns = ["series", "date", "value", "toparts"]),
    (model = MyGdeltDocTimelineToneEndpointModel, mode = "timelinetone", fixture = "doc_timelinetone.json",
        columns = ["series", "date", "value"]),
    (model = MyGdeltDocTimelineLanguageEndpointModel, mode = "timelinelang", fixture = "doc_timelinelang.json",
        columns = ["series", "date", "value"]),
    (model = MyGdeltDocTimelineSourceCountryEndpointModel, mode = "timelinesourcecountry", fixture = "doc_timelinesourcecountry.json",
        columns = ["series", "date", "value"]),
    (model = MyGdeltDocToneChartEndpointModel, mode = "tonechart", fixture = "doc_tonechart.json",
        columns = ["bin", "count", "toparts"]),
    (model = MyGdeltDocWordCloudImageTagsEndpointModel, mode = "wordcloudimagetags", fixture = "doc_wordcloudimagetags.json",
        columns = ["label", "count"]),
    (model = MyGdeltDocWordCloudImageWebTagsEndpointModel, mode = "wordcloudimagewebtags", fixture = "doc_wordcloudimagewebtags.json",
        columns = ["label", "count"]),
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

@testset "DOC 2.0: a list of images keeps every key of an image" begin

    model = MyGdeltDocImageCollageInfoEndpointModel;

    # the three image modes have the same default handler -
    for name ∈ [MyGdeltDocImageCollageEndpointModel, MyGdeltDocImageCollageInfoEndpointModel,
        MyGdeltDocImageCollageShareEndpointModel]
        @test names(GdeltSDK._default_handler(name, "{}")) == ["imageurl", "sourcearticleurl"]
    end

    # no images: no rows, and the two columns of text -
    nothing_found = process_images_response_dataframe(model, "{}");
    @test nrow(nothing_found) == 0
    @test names(nothing_found) == ["imageurl", "sourcearticleurl"]
    @test eltype(nothing_found.imageurl) == String && eltype(nothing_found.sourcearticleurl) == String

    # a key beyond the two becomes a further column, in the order of the answer -
    body = """{"imagecollage": [
        {"imageurl": "https://a.example/1.jpg", "sourcearticleurl": "https://a.example/1", "seen": 3, "pages": ["https://b.example/1"]},
        {"imageurl": "https://a.example/2.jpg", "seen": 7}]}""";
    table = process_images_response_dataframe(model, body);
    @test names(table) == ["imageurl", "sourcearticleurl", "seen", "pages"]
    @test table.imageurl == ["https://a.example/1.jpg", "https://a.example/2.jpg"]
    @test table.sourcearticleurl == ["https://a.example/1", ""]
    @test table.seen == [3, 7]
    @test table.pages[1] == ["https://b.example/1"]
    @test ismissing(table.pages[2])

    # an answer whose form GDELT changed, and a plain-text error -
    @test_throws GdeltError process_images_response_dataframe(model, "{\"imagecollage\": [5]}")
    @test_throws GdeltError process_images_response_dataframe(model, "{\"imagecollage\": 5}")
    @test_throws GdeltError process_images_response_dataframe(model, "Please limit requests to one every 5 seconds.")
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
    @test ismissing(only(process_tonechart_response_dataframe(model, "{\"tonechart\": [{\"bin\": 1}]}").count))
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

# === CONTEXT 2.0, TV 2.0, TV AI, AND GKG GEOJSON 1.0 BELOW HERE ============= #

const CONTEXT_ADDRESS = "https://api.gdeltproject.org/api/v2/context/context";
const TV_ADDRESS = "https://api.gdeltproject.org/api/v2/tv/tv";
const TVAI_ADDRESS = "https://api.gdeltproject.org/api/v2/tvai/tvai";
const GEOJSON_ADDRESS = "https://api.gdeltproject.org/api/v1/gkg_geojson";

const TIMELINE_COLUMNS = ["series", "date", "value"];
const WORDCLOUD_COLUMNS = ["label", "count"];
const TV_CLIP_COLUMNS = ["preview_url", "ia_show_id", "date", "station", "show", "show_date", "preview_thumb", "snippet"];
const TVAI_CLIP_COLUMNS = ["iaClipUrl", "iaShowId", "date", "station", "show", "dateShow", "iaThumbnailUrl",
    "ocr", "asr", "caption", "captionNlp", "visualEntities"];

# every mode of the TV 2.0 API and of the TV AI API: the model, the address of
# its API, the mode that its url sets, its fixture, the columns of its table,
# and the group of fields that the model takes -
#   :clips     the query, the search window, last24, maxrecords, and sort
#   :timeline  the query, the search window, last24, datacomb, dateres, timelinesmooth, and timezoneadj
#   :chart     the fields of :timeline but timelinesmooth
#   :plain     the query, the search window, and last24
#   :entities  maxrecords alone
#   :none      no field
# A :timeline or :chart mode of the TV 2.0 API also takes datanorm.
const TELEVISION_MODES = [
    (model = MyGdeltTelevisionClipGalleryEndpointModel, address = TV_ADDRESS, mode = "clipgallery", group = :clips,
        fixture = "tv_clipgallery.json", columns = TV_CLIP_COLUMNS),
    (model = MyGdeltTelevisionShowChartEndpointModel, address = TV_ADDRESS, mode = "showchart", group = :chart,
        fixture = "tv_showchart.json", columns = ["show", "count"]),
    (model = MyGdeltTelevisionStationChartEndpointModel, address = TV_ADDRESS, mode = "stationchart", group = :chart,
        fixture = "tv_stationchart.json", columns = ["station", "count"]),
    (model = MyGdeltTelevisionStationDetailsEndpointModel, address = TV_ADDRESS, mode = "stationdetails", group = :none,
        fixture = "tv_stationdetails.json", columns = ["StationID", "Description", "Market", "Network", "StartDate", "EndDate"]),
    (model = MyGdeltTelevisionTimelineVolumeEndpointModel, address = TV_ADDRESS, mode = "timelinevol", group = :timeline,
        fixture = "tv_timelinevol.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel, address = TV_ADDRESS, mode = "timelinevolheatmap", group = :timeline,
        fixture = "tv_timelinevolheatmap.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionTimelineVolumeStreamEndpointModel, address = TV_ADDRESS, mode = "timelinevolstream", group = :timeline,
        fixture = "tv_timelinevolstream.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel, address = TV_ADDRESS, mode = "timelinevolnorm", group = :timeline,
        fixture = "tv_timelinevolnorm.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionTrendingTopicsEndpointModel, address = TV_ADDRESS, mode = "trendingtopics", group = :none,
        fixture = "tv_trendingtopics.json", columns = ["list", "station", "topic"]),
    (model = MyGdeltTelevisionWordCloudEndpointModel, address = TV_ADDRESS, mode = "wordcloud", group = :plain,
        fixture = "tv_wordcloud.json", columns = WORDCLOUD_COLUMNS),
    (model = MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, address = TVAI_ADDRESS, mode = "capnlpentitydetails", group = :entities,
        fixture = "tvai_capnlpentitydetails.json", columns = ["mid", "label"]),
    (model = MyGdeltTelevisionAIClipGalleryEndpointModel, address = TVAI_ADDRESS, mode = "clipgallery", group = :clips,
        fixture = "tvai_clipgallery.json", columns = TVAI_CLIP_COLUMNS),
    (model = MyGdeltTelevisionAIShowChartEndpointModel, address = TVAI_ADDRESS, mode = "showchart", group = :chart,
        fixture = "tvai_showchart.json", columns = ["show", "count"]),
    (model = MyGdeltTelevisionAIStationChartEndpointModel, address = TVAI_ADDRESS, mode = "stationchart", group = :chart,
        fixture = "tvai_stationchart.json", columns = ["station", "count"]),
    (model = MyGdeltTelevisionAIStationDetailsEndpointModel, address = TVAI_ADDRESS, mode = "stationdetails", group = :none,
        fixture = "tvai_stationdetails.json", columns = ["StationID", "Label", "LabelLong"]),
    (model = MyGdeltTelevisionAITimelineVolumeEndpointModel, address = TVAI_ADDRESS, mode = "timelinevol", group = :timeline,
        fixture = "tvai_timelinevol.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel, address = TVAI_ADDRESS, mode = "timelinevolheatmap", group = :timeline,
        fixture = "tvai_timelinevolheatmap.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionAITimelineVolumeStreamEndpointModel, address = TVAI_ADDRESS, mode = "timelinevolstream", group = :timeline,
        fixture = "tvai_timelinevolstream.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel, address = TVAI_ADDRESS, mode = "timelinevolnorm", group = :timeline,
        fixture = "tvai_timelinevolnorm.json", columns = TIMELINE_COLUMNS),
    (model = MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, address = TVAI_ADDRESS, mode = "visualentitydetails", group = :entities,
        fixture = "tvai_visualentitydetails.json", columns = ["label"]),
    (model = MyGdeltTelevisionAIWordCloudAsrEndpointModel, address = TVAI_ADDRESS, mode = "wordcloudasr", group = :plain,
        fixture = "tvai_wordcloudasr.json", columns = WORDCLOUD_COLUMNS),
    (model = MyGdeltTelevisionAIWordCloudCapEndpointModel, address = TVAI_ADDRESS, mode = "wordcloudcap", group = :plain,
        fixture = "tvai_wordcloudcap.json", columns = WORDCLOUD_COLUMNS),
    (model = MyGdeltTelevisionAIWordCloudCapNlpEndpointModel, address = TVAI_ADDRESS, mode = "wordcloudcapnlp", group = :plain,
        fixture = "tvai_wordcloudcapnlp.json", columns = WORDCLOUD_COLUMNS),
    (model = MyGdeltTelevisionAIWordCloudOcrEndpointModel, address = TVAI_ADDRESS, mode = "wordcloudocr", group = :plain,
        fixture = "tvai_wordcloudocr.json", columns = WORDCLOUD_COLUMNS),
    (model = MyGdeltTelevisionAIWordCloudVisualEndpointModel, address = TVAI_ADDRESS, mode = "wordcloudvisual", group = :plain,
        fixture = "tvai_wordcloudvisual.json", columns = WORDCLOUD_COLUMNS),
];

@testset "TV 2.0 and TV AI: build and url of every mode" begin

    client = GdeltClient();

    @test length(TELEVISION_MODES) == 25
    @testset "$(row.model)" for row ∈ TELEVISION_MODES

        name = row.model;
        @test name <: AbstractGdeltTelevisionEndpointModel
        @test_throws ArgumentError build(name, (limit = 5,))                              # unknown key

        # a model with a field is not complete before the build method sets the field -
        if (row.group != :none && row.group != :entities)
            @test_throws ArgumentError url(client, name())
        end

        # a mode that takes no field, and a mode that takes maxrecords alone -
        if (row.group == :none || row.group == :entities)
            @test url(client, build(name)) == row.address * "?mode=$(row.mode)&format=json"
            @test url(client, build(name, NamedTuple())) == row.address * "?mode=$(row.mode)&format=json"
            @test url(client, name()) == row.address * "?mode=$(row.mode)&format=json"
            @test_throws ArgumentError build(name, (query = "x",))
            @test_throws ArgumentError build(name, (timespan = "1d",))
            if (row.group == :entities)
                @test url(client, build(name, (maxrecords = 100,))) == row.address * "?mode=$(row.mode)&format=json&maxrecords=100"
                @test_throws ArgumentError build(name, (maxrecords = 0,))
                @test_throws ArgumentError build(name, (maxrecords = "5",))
            else
                @test_throws ArgumentError build(name, (maxrecords = 5,))
            end
            continue;
        end

        # the query alone is enough, and url sets the mode and the format -
        start = row.address * "?query=x&mode=$(row.mode)&format=json";
        model = build(name, (query = "inflation station:CNN",));
        @test url(client, model) == row.address * "?query=inflation%20station%3ACNN&mode=$(row.mode)&format=json"
        @test_throws ArgumentError build(name)                                            # query is required
        @test_throws ArgumentError build(name, (query = " ",))

        # the search window, and the newest 24 hours -
        windowed = build(name, (query = "x", startdatetime = "20240901000000", enddatetime = "20240908000000"));
        @test url(client, windowed) == start * "&startdatetime=20240901000000&enddatetime=20240908000000"
        for unit ∈ ["h", "hours", "d", "days", "w", "weeks", "m", "months", "y", "years"]
            @test url(client, build(name, (query = "x", timespan = "2" * unit))) == start * "&timespan=2" * unit
        end
        @test_throws ArgumentError build(name, (query = "x", timespan = "15min"))         # not a television unit
        @test_throws ArgumentError build(name, (query = "x", timespan = "1d", enddatetime = "20240908000000"))
        @test url(client, build(name, (query = "x", last24 = true))) == start * "&last24=yes"
        @test url(client, build(name, (query = "x", last24 = false))) == start
        @test_throws ArgumentError build(name, (query = "x", last24 = "yes"))

        # a field that is changed after build is checked again by url -
        model.query = "";
        @test_throws ArgumentError url(client, model)

        # the fields of the group of the mode, and the fields of the other groups -
        if (row.group == :clips)
            @test url(client, build(name, (query = "x", maxrecords = 3000, sort = "dateasc"))) == start * "&maxrecords=3000&sort=dateasc"
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 3001))
            @test_throws ArgumentError build(name, (query = "x", sort = "tonedesc"))
            @test_throws ArgumentError build(name, (query = "x", dateres = "day"))
        elseif (row.group == :timeline || row.group == :chart)
            shaped = build(name, (query = "x", datacomb = "combined", dateres = "day", timezoneadj = "-05:00"));
            @test url(client, shaped) == start * "&datacomb=combined&dateres=day&timezoneadj=-05%3A00"
            @test url(client, build(name, (query = "x", datacomb = "sep"))) == start * "&datacomb=sep"
            @test url(client, build(name, (query = "x", timezoneadj = "+05:45"))) == start * "&timezoneadj=%2B05%3A45"
            @test_throws ArgumentError build(name, (query = "x", dateres = "minute"))
            @test_throws ArgumentError build(name, (query = "x", timezoneadj = "-5"))
            @test_throws ArgumentError build(name, (query = "x", datacomb = "all"))
            @test_throws ArgumentError build(name, (query = "x", datacomb = true))
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 5))

            # the normalization is a field of the TV 2.0 API alone -
            if (row.address == TV_ADDRESS)
                @test url(client, build(name, (query = "x", datanorm = "raw"))) == start * "&datanorm=raw"
                @test_throws ArgumentError build(name, (query = "x", datanorm = "percent"))
            else
                @test_throws ArgumentError build(name, (query = "x", datanorm = "raw"))
            end

            # the smoothing is a field of the timelines alone -
            if (row.group == :timeline)
                @test url(client, build(name, (query = "x", timelinesmooth = 30))) == start * "&timelinesmooth=30"
                @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 31))
            else
                @test_throws ArgumentError build(name, (query = "x", timelinesmooth = 5))
            end
        else
            @test_throws ArgumentError build(name, (query = "x", maxrecords = 5))
            @test_throws ArgumentError build(name, (query = "x", dateres = "day"))
        end
    end
end

"""
    api_server(fixtures::Dict{String,String}, empty::Ref{Bool}) -> Tuple{HTTP.Server,String}

Start a local server that answers a query API request with a fixture, or with
`{}` while `empty[]` is `true`. The key of a fixture in `fixtures` is the path
of the request, a space, and the `mode` that the request names, e.g.
`"/api/v2/tv/tv clipgallery"`, because the TV 2.0 API and the TV AI API have
modes of the same name.
"""
function api_server(fixtures::Dict{String,String}, empty::Ref{Bool})::Tuple{HTTP.Server,String}

    function respond(request::HTTP.Request)::HTTP.Response
        if (empty[] == true)
            return HTTP.Response(200, "{}");
        end
        address = HTTP.URI(request.target);
        key = address.path * " " * HTTP.queryparams(address)["mode"];
        return HTTP.Response(200, fixture(fixtures[key]));
    end

    return start_server(respond);
end

@testset "TV 2.0 and TV AI: api returns the table of every mode" begin

    fixtures = Dict{String,String}();
    for row ∈ TELEVISION_MODES
        fixtures[replace(row.address, "https://api.gdeltproject.org" => "") * " " * row.mode] = row.fixture;
    end

    empty = Ref(false);
    server, base_url = api_server(fixtures, empty);
    try
        @testset "$(row.model)" for row ∈ TELEVISION_MODES

            model = nothing;
            if (row.group == :none || row.group == :entities)
                model = build(row.model);
            else
                model = build(row.model, (query = "inflation station:CNN",));
            end
            parsed = JSON.parse(String(fixture(row.fixture)));

            # the rows of the fixture, under the columns of the mode -
            empty[] = false;
            table = api(test_client(base_url), model);
            @test table isa DataFrame
            @test names(table) == row.columns
            if (row.mode == "trendingtopics")
                @test nrow(table) == 0                # every list of topics of the fixture is empty
            else
                @test nrow(table) == fixture_rows(parsed)
                @test nrow(table) > 0
            end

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

@testset "TV 2.0 and TV AI: the values of the clips, the stations, the charts, and the entities" begin

    # the clips of the TV 2.0 API -
    body = String(fixture("tv_clipgallery.json"));
    clips = JSON.parse(body)["clips"];
    table = process_clips_response_dataframe(MyGdeltTelevisionClipGalleryEndpointModel, body);
    @test table.preview_url[1] == clips[1]["preview_url"]
    @test table.snippet[5] == clips[5]["snippet"]
    @test eltype(table.date) == DateTime && eltype(table.show_date) == DateTime
    @test table.date[1] == DateTime(clips[1]["date"], dateformat"yyyy-mm-ddTHH:MM:SSZ")
    @test metadata(table, "title") == "inflation station:CNN"

    # the clips of the TV AI API have other keys -
    body = String(fixture("tvai_clipgallery.json"));
    clips = JSON.parse(body)["clips"];
    table = process_clips_response_dataframe(MyGdeltTelevisionAIClipGalleryEndpointModel, body);
    @test table.iaClipUrl[1] == clips[1]["iaClipUrl"]
    @test table.ocr[1] == clips[1]["ocr"]
    @test eltype(table.dateShow) == DateTime

    # the stations: the TV 2.0 API gives the first and the last day of each station -
    body = String(fixture("tv_stationdetails.json"));
    stations = JSON.parse(body)["station_details"];
    table = process_stations_response_dataframe(MyGdeltTelevisionStationDetailsEndpointModel, body);
    @test table.StationID[1] == stations[1]["StationID"]
    @test eltype(table.StartDate) == DateTime
    @test table.EndDate[1] == DateTime(stations[1]["EndDate"], dateformat"yyyymmddTHHMMSSZ")
    table = process_stations_response_dataframe(MyGdeltTelevisionAIStationDetailsEndpointModel, String(fixture("tvai_stationdetails.json")));
    @test table.StationID == ["KGO", "KPIX", "KNTV", "CNN", "MSNBC", "FOXNEWS", "BBCNEWS"]
    @test table.Label[1] == "ABC"

    # the charts: a share or a count for each show or station, and what GDELT says about the query -
    body = String(fixture("tv_showchart.json"));
    shows = JSON.parse(body)["showchart"];
    table = process_chart_response_dataframe(MyGdeltTelevisionShowChartEndpointModel, body);
    @test table.show[1] == shows[1]["show"]
    @test table.count[1] == shows[1]["count"]
    @test eltype(table.count) == Float64
    @test metadata(table, "date_resolution") == "hour"
    table = process_chart_response_dataframe(MyGdeltTelevisionAIStationChartEndpointModel, String(fixture("tvai_stationchart.json")));
    @test table.station == ["CNN"]
    @test table.count == [526.0]

    # the entities that the capnlp and the visual operators of the TV AI API search for -
    table = process_entities_response_dataframe(MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, String(fixture("tvai_capnlpentitydetails.json")));
    @test table.mid[1] == "/m/09c7w0" && table.label[1] == "U.S."
    table = process_entities_response_dataframe(MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, String(fixture("tvai_visualentitydetails.json")));
    @test table.label[1] == "person"

    # a word cloud keeps what GDELT says about the query -
    cloud = process_wordcloud_response_dataframe(MyGdeltTelevisionWordCloudEndpointModel, String(fixture("tv_wordcloud.json")));
    @test metadata(cloud, "title") == "inflation station:CNN"

    # a handler that is given a model of another endpoint has no list to read -
    @test_throws ArgumentError process_clips_response_dataframe(MyGdeltDocArticleListEndpointModel, "{}")

    # a plain-text error that GDELT sends with HTTP 200 -
    @test_throws GdeltError process_clips_response_dataframe(MyGdeltTelevisionClipGalleryEndpointModel, "Invalid station.")
end

@testset "TV 2.0: the trending topics" begin

    model = MyGdeltTelevisionTrendingTopicsEndpointModel;

    # the fixture: every list of topics is empty, and the time of the lists is in the metadata -
    table = process_trending_topics_response_dataframe(model, String(fixture("tv_trendingtopics.json")));
    @test nrow(table) == 0
    @test metadata(table, "DateGenerated") == JSON.parse(String(fixture("tv_trendingtopics.json")))["DateGenerated:"]

    # one row per topic: the two overall lists have no station -
    body = """{"DateGenerated:": "20261212T133000Z",
        "OverallTrendingTopics": ["budget", "storm"],
        "StationTrendingTopics": [{"Station": "CNN", "Topics": ["vote"]}, {"Station": "CNBC", "Topics": []}],
        "StationTopTopics": [{"Station": "CNN", "Topics": ["senate", "court"]}],
        "OverallTrendingPhrases": ["rate cut"]}""";
    table = process_trending_topics_response_dataframe(model, body);
    @test names(table) == ["list", "station", "topic"]
    @test table.list == ["OverallTrendingTopics", "OverallTrendingTopics", "StationTrendingTopics",
        "StationTopTopics", "StationTopTopics", "OverallTrendingPhrases"]
    @test isequal(table.station, [missing, missing, "CNN", "CNN", "CNN", missing])
    @test table.topic == ["budget", "storm", "vote", "senate", "court", "rate cut"]

    # a list that is not a list -
    @test_throws GdeltError process_trending_topics_response_dataframe(model, "{\"OverallTrendingTopics\": 5}")
end

@testset "Context 2.0" begin

    name = MyGdeltContextArticleListEndpointModel;
    client = GdeltClient();
    start = CONTEXT_ADDRESS * "?query=x&mode=artlist&format=json";

    @test name <: AbstractGdeltContextEndpointModel
    model = build(name, (query = "inflation", timespan = "1d", maxrecords = 3, isquote = true, searchlang = "spanish", sort = "datedesc"));
    @test url(client, model) == CONTEXT_ADDRESS * "?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=3&isquote=1&searchlang=spanish&sort=datedesc"
    @test url(client, build(name, (query = "x", isquote = false))) == start
    @test url(client, build(name, (query = "x", startdatetime = "20261210000000", enddatetime = "20261211000000"))) ==
        start * "&startdatetime=20261210000000&enddatetime=20261211000000"

    @test_throws ArgumentError build(name)                                                # query is required
    @test_throws ArgumentError build(name, (query = "x", limit = 5))                      # unknown key
    @test_throws ArgumentError build(name, (query = "x", maxrecords = 201))               # 1 to 200
    @test_throws ArgumentError build(name, (query = "x", sort = "tonedesc"))              # datedesc or dateasc
    @test_throws ArgumentError build(name, (query = "x", isquote = 1))                    # true or false
    @test_throws ArgumentError build(name, (query = "x", searchlang = " "))
    @test_throws ArgumentError build(name, (query = "x", timespan = "1y"))                # not a Context 2.0 unit
    @test_throws ArgumentError url(client, name())                                        # never built

    # api: one row per sentence that matches the query -
    server, base_url = api_server(Dict("/api/v2/context/context artlist" => "context_artlist.json"), Ref(false));
    try
        sentences = JSON.parse(String(fixture("context_artlist.json")))["articles"];
        table = api(test_client(base_url), build(name, (query = "inflation",)));
        @test names(table) == ["url", "title", "seendate", "socialimage", "domain", "language", "isquote", "sentence", "context"]
        @test nrow(table) == length(sentences)
        @test table.sentence[1] == sentences[1]["sentence"]
        @test table.context[3] == sentences[3]["context"]
        @test eltype(table.seendate) == DateTime
        @test eltype(table.isquote) == Int64
        @test table.isquote[1] == sentences[1]["isquote"]
    finally
        close(server);
    end

    # GDELT answers {} when nothing matches -
    nothing_found = process_context_articles_response_dataframe(name, "{}");
    @test nrow(nothing_found) == 0
    @test names(nothing_found) == ["url", "title", "seendate", "socialimage", "domain", "language", "isquote", "sentence", "context"]
end

@testset "GKG GeoJSON 1.0" begin

    name = MyGdeltGkgGeoJsonEndpointModel;
    client = GdeltClient();

    @test name <: AbstractGdeltGeoEndpointModel

    # url writes the parameter names in upper case, and keeps the commas of a list -
    model = build(name, (query = "lang:Arabic,FOOD_SECURITY", timespan = 1440, outputtype = 1,
        outputfields = "name,url,tone", gcamvar = "c8.3", maxrows = 100));
    @test url(client, model) == GEOJSON_ADDRESS *
        "?QUERY=lang%3AArabic,FOOD_SECURITY&TIMESPAN=1440&OUTPUTTYPE=1&OUTPUTFIELDS=name,url,tone&GCAMVAR=c8.3&MAXROWS=100"

    # no field is required: GDELT then returns every location of the last hour -
    @test url(client, build(name)) == GEOJSON_ADDRESS
    @test url(client, build(name, (query = "geoname:Texas, United States",))) == GEOJSON_ADDRESS * "?QUERY=geoname%3ATexas,%20United%20States"

    @test_throws ArgumentError build(name, (mode = "artlist",))                           # unknown key
    @test_throws ArgumentError build(name, (query = " ",))
    @test_throws ArgumentError build(name, (timespan = 14,))                              # 15 to 1440 minutes
    @test_throws ArgumentError build(name, (timespan = 1441,))
    @test_throws ArgumentError build(name, (timespan = "1d",))                            # a number of minutes
    @test_throws ArgumentError build(name, (outputtype = 3,))                             # 1 or 2
    @test_throws ArgumentError build(name, (outputfields = "name,title",))                # title is not a field
    @test_throws ArgumentError build(name, (outputfields = "",))
    @test_throws ArgumentError build(name, (maxrows = 0,))                                # 1 to 250000
    @test_throws ArgumentError build(name, (maxrows = 250001,))
    @test_throws ArgumentError url(client, name())                                        # never built
    model.timespan = 5;
    @test_throws ArgumentError url(client, model)

    # api: one row per feature, with the coordinates and each property as a column -
    targets = String[];
    answer = Ref(fixture("gkg_geojson.json"));
    server, base_url = start_server() do request
        push!(targets, request.target);
        return HTTP.Response(200, answer[]);
    end
    try
        features = JSON.parse(String(fixture("gkg_geojson.json")))["features"];
        request = build(name, (query = "ECON_INFLATION", timespan = 1440, outputfields = "name,url"));
        table = api(test_client(base_url), request);
        @test targets[1] == "/api/v1/gkg_geojson?QUERY=ECON_INFLATION&TIMESPAN=1440&OUTPUTFIELDS=name,url"
        @test names(table) == ["longitude", "latitude", "urlpubtimedate", "name", "url"]
        @test nrow(table) == length(features)
        @test eltype(table.longitude) == Float64 && eltype(table.latitude) == Float64
        @test table.longitude[1] == features[1]["geometry"]["coordinates"][1]
        @test table.latitude[1] == features[1]["geometry"]["coordinates"][2]
        @test table.name[1] == features[1]["properties"]["name"]
        @test table.url[end] == features[end]["properties"]["url"]
        @test eltype(table.urlpubtimedate) == DateTime
        @test table.urlpubtimedate[1] == DateTime(features[1]["properties"]["urlpubtimedate"], dateformat"yyyy-mm-ddTHH:MM:SSZ")

        # no features: the coordinates and publication time keep their columns -
        answer[] = Vector{UInt8}("{\"type\": \"FeatureCollection\", \"features\": []}");
        nothing_found = api(test_client(base_url), request);
        @test nrow(nothing_found) == 0
        @test names(nothing_found) == ["longitude", "latitude", "urlpubtimedate"]
        @test eltype(nothing_found.longitude) == Float64
    finally
        close(server);
    end

    # a property that some features lack is missing there, and a number stays a number -
    body = """{"type": "FeatureCollection", "features": [
        {"type": "Feature", "geometry": {"type": "Point", "coordinates": [10.5, -3]}, "properties": {"name": "A", "urltone": -1.5}},
        {"type": "Feature", "geometry": {"type": "Point", "coordinates": [0, 45.25]}, "properties": {"name": "B", "urltone": 2, "geores": 3}}]}""";
    table = process_geojson_response_dataframe(name, body);
    @test names(table) == ["longitude", "latitude", "urlpubtimedate", "name", "urltone", "geores"]
    @test table.longitude == [10.5, 0.0] && table.latitude == [-3.0, 45.25]
    @test table.urltone == [-1.5, 2.0]
    @test isequal(table.geores, [missing, 3])

    # an answer whose form GDELT changed, and a plain-text error -
    @test_throws GdeltError process_geojson_response_dataframe(name, "{\"features\": [{\"properties\": {\"name\": \"A\"}}]}")
    @test_throws GdeltError process_geojson_response_dataframe(name, "{\"features\": 5}")
    @test_throws GdeltError process_geojson_response_dataframe(name, "Timespan too long.")
end

# === CONTEXT 2.0, TV 2.0, TV AI, AND GKG GEOJSON 1.0 ABOVE HERE ============= #
