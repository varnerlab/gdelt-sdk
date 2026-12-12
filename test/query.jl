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
