# =============================================================================
# GdeltSDK | tests of the other datasets and of the lookup tables
# =============================================================================
# The datasets of data.gdeltproject.org that are not GDELT 2.0 or GDELT 1.0:
# the graphs, the ngrams, the Visual Global Knowledge Graph, and the six lookup
# tables. A local server answers each request with the fixture of its address.
# =============================================================================
using GdeltSDK
using DataFrames
using Dates

import CodecZlib
import HTTP

# the columns of every file list -
const FILE_LIST_COLUMNS = ["time", "url", "name", "size", "md5"];

# One row per model: the data of a build(...) call, the address that the url
# method gives under the host of the files, the fixture that answers the
# address, the number of rows of the table, and the names of its columns. The
# columns of a JSON-lines file are the keys of the first line of the fixture,
# followed by the keys that only a later line has.
const DATASETS = [

    # the graphs that GDELT writes each minute -
    (model = MyGdeltQuotationGraphFileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/gqg/20261212120100.gqg.json.gz", fixture = "gqg.json.gz", rows = 5,
        columns = ["date", "url", "title", "lang", "quotes"]),
    (model = MyGdeltEmbeddedMetadataGraphFileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/gemg/20261212120100.gemg.json.gz", fixture = "gemg.json.gz", rows = 5,
        columns = ["date", "url", "title", "lang", "jsonld", "metatags"]),
    (model = MyGdeltRelationshipGraphFileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/grg/20261212120100.grg.vcn.json.gz", fixture = "grg.json.gz", rows = 5,
        columns = ["date", "pre", "verb", "post", "urls"]),
    (model = MyGdeltDifferenceGraphFileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/gdg/20261212120100.gdg.v3.json.gz", fixture = "gdg.json.gz", rows = 5,
        columns = ["fetchdate_orig", "page_domain_root", "page_title", "page_domain_full", "fetchdate_check",
            "status", "page_lang", "page_url", "http_code", "http_size", "redirect_url"]),
    (model = MyGdeltWebNGrams3FileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/webngrams/20261212120100.webngrams.json.gz", fixture = "web_ngrams3.json.gz", rows = 5,
        columns = ["date", "ngram", "lang", "type", "pos", "pre", "post", "url"]),
    (model = MyGdeltArticleListFileEndpointModel, data = (stamp = "20261212120100",),
        address = "/gdeltv3/gal/20261212120100.gal.json.gz", fixture = "gal.json.gz", rows = 5,
        columns = ["date", "url", "domain", "outletName", "outletLogo", "outletTwitter", "title", "image",
            "desc", "lang", "author"]),

    # the Global Frontpage Graph -
    (model = MyGdeltFrontpageGraphLatestFilesEndpointModel, data = NamedTuple(),
        address = "/gdeltv3/gfg/alpha/lastupdate.txt", fixture = "gfg_lastupdate.txt", rows = 1,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltFrontpageGraphFileEndpointModel, data = (stamp = "20250601120000",),
        address = "/gdeltv3/gfg/alpha/20250601120000.LINKS.TXT.gz", fixture = "gfg.txt.gz", rows = 5,
        columns = GDELT_FRONTPAGE_GRAPH_COLUMNS),

    # the Global Geographic Graph, and the Global Entity Graph -
    (model = MyGdeltGeographicGraphFileListEndpointModel, data = NamedTuple(),
        address = "/gdeltv3/ggg/MASTERFILELIST.TXT", fixture = "ggg_masterfilelist.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltGeographicGraphFileEndpointModel, data = (date = "20261201",),
        address = "/gdeltv3/ggg/20261201.ggg.v1.english.json.gz", fixture = "ggg.json.gz", rows = 5,
        columns = ["DateTime", "URL", "Title", "LangCode", "DocTone", "DomainCountryCode", "Location", "Lat",
            "Lon", "CountryCode", "Adm1Code", "GeoType", "ContextualText", "the_geom", "Adm2Code"]),
    (model = MyGdeltEntityGraphFileListEndpointModel, data = NamedTuple(),
        address = "/gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT", fixture = "geg_masterfilelist.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltEntityGraphFileEndpointModel, data = (stamp = "20260618222300",),
        address = "/gdeltv3/geg_gcnlapi/20260618222300.geg-gcnlapi.json.gz", fixture = "geg.json.gz", rows = 5,
        columns = ["score", "entities", "url", "magnitude", "lang", "polarity", "date"]),

    # the Web NGrams -
    (model = MyGdeltWebNGramsLatestFilesEndpointModel, data = NamedTuple(),
        address = "/gdeltv3/web/ngrams/LASTUPDATE.TXT", fixture = "web_ngrams_lastupdate.txt", rows = 3,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltWebNGramsFileListEndpointModel, data = NamedTuple(),
        address = "/gdeltv3/web/ngrams/MASTERFILELIST.TXT", fixture = "web_ngrams_masterfilelist.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltWebNGramsFileEndpointModel, data = (stamp = "20261212144500", kind = "1gram"),
        address = "/gdeltv3/web/ngrams/20261212144500.1gram.txt.gz", fixture = "web_ngrams_1gram.txt.gz", rows = 5,
        columns = GDELT_WEB_NGRAM_COLUMNS),
    (model = MyGdeltWebCharGramsFileEndpointModel, data = (stamp = "20261212144500",),
        address = "/gdeltv3/web/ngrams/20261212144500.chargram.txt.gz", fixture = "web_chargrams.txt.gz", rows = 5,
        columns = GDELT_WEB_CHARGRAM_COLUMNS),

    # the ngrams of television and radio news -
    (model = MyGdeltTelevisionNGramsFileListEndpointModel, data = (station = "CNN",),
        address = "/gdeltv3/iatv/ngrams/FILELIST-CNN.TXT", fixture = "tv_ngrams_filelist.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltTelevisionNGramsFileEndpointModel, data = (date = "20241010", station = "CNN", kind = "1gram"),
        address = "/gdeltv3/iatv/ngrams/20241010.CNN.1gram.txt.gz", fixture = "tv_ngrams_1gram.txt.gz", rows = 5,
        columns = GDELT_TV_NGRAM_COLUMNS),
    (model = MyGdeltTelevisionNGrams2FileListEndpointModel, data = (date = "20200601",),
        address = "/gdeltv3/iatv/ngramsv2/20200601.txt", fixture = "tv_ngrams2_inventory.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltTelevisionNGrams2FileEndpointModel,
        data = (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "1gram"),
        address = "/gdeltv3/iatv/ngramsv2/ALJAZ_20200601_000000_NEWS_LIVE_-_30.1gram.v2.txt.gz",
        fixture = "tv_ngrams2_1gram.txt.gz", rows = 5, columns = GDELT_TV_NGRAM2_COLUMNS),
    (model = MyGdeltRadioNGramsFileListEndpointModel, data = (date = "20200601",),
        address = "/gdeltv3/iaradio/ngrams/20200601.txt", fixture = "radio_ngrams_inventory.txt", rows = 20,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltRadioNGramsFileEndpointModel,
        data = (show = "BBC_World_Service_20200601_000000", kind = "1gram"),
        address = "/gdeltv3/iaradio/ngrams/BBC_World_Service_20200601_000000.1gram.txt.gz",
        fixture = "radio_ngrams_1gram.txt.gz", rows = 5, columns = GDELT_RADIO_NGRAM_COLUMNS),

    # the Visual Global Knowledge Graph -
    (model = MyGdeltVisualGkgLatestFilesEndpointModel, data = NamedTuple(),
        address = "/gdeltv2_cloudvision/lastupdate.txt", fixture = "vgkg_lastupdate.txt", rows = 1,
        columns = FILE_LIST_COLUMNS),
    (model = MyGdeltVisualGkgFileEndpointModel, data = (stamp = "20220222160000",),
        address = "/gdeltv2_cloudvision/20220222160000.imagetags.csv.gz", fixture = "vgkg.csv.gz", rows = 5,
        columns = GDELT_VISUAL_GKG_COLUMNS),

    # the lookup tables -
    (model = MyGdeltThemesLookupEndpointModel, data = NamedTuple(),
        address = "/api/v2/guides/LOOKUP-GKGTHEMES.TXT", fixture = "lookup_gkgthemes.txt", rows = 5,
        columns = ["theme", "count"]),
    (model = MyGdeltCountriesLookupEndpointModel, data = NamedTuple(),
        address = "/api/v2/guides/LOOKUP-COUNTRIES.TXT", fixture = "lookup_countries.txt", rows = 5,
        columns = ["code", "name"]),
    (model = MyGdeltLanguagesLookupEndpointModel, data = NamedTuple(),
        address = "/api/v2/guides/LOOKUP-LANGUAGES.TXT", fixture = "lookup_languages.txt", rows = 5,
        columns = ["code", "name"]),
    (model = MyGdeltImageTagsLookupEndpointModel, data = NamedTuple(),
        address = "/api/v2/guides/LOOKUP-IMAGETAGS.TXT", fixture = "lookup_imagetags.txt", rows = 5,
        columns = ["tag", "count"]),
    (model = MyGdeltImageWebTagsLookupEndpointModel, data = NamedTuple(),
        address = "/api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT", fixture = "lookup_imagewebtags.txt", rows = 5,
        columns = ["tag", "count"]),
    (model = MyGdeltGcamCodebookLookupEndpointModel, data = NamedTuple(),
        address = "/documentation/GCAM-MASTER-CODEBOOK.TXT", fixture = "lookup_gcam.txt", rows = 5,
        columns = GDELT_GCAM_COLUMNS),
];

# One row per build(...) call that has to fail: the model, and data that the
# model refuses.
const REFUSED_DATASETS = [

    # a stamp is 14 digits that name a real time -
    (MyGdeltQuotationGraphFileEndpointModel, NamedTuple()),
    (MyGdeltQuotationGraphFileEndpointModel, (stamp = "2026121212010",)),
    (MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261312120100",)),
    (MyGdeltQuotationGraphFileEndpointModel, (stamp = 20261212120100,)),
    (MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100", translated = true)),
    (MyGdeltEmbeddedMetadataGraphFileEndpointModel, (stamp = "today",)),
    (MyGdeltRelationshipGraphFileEndpointModel, (stamp = "",)),
    (MyGdeltDifferenceGraphFileEndpointModel, (date = "20261212",)),
    (MyGdeltWebNGrams3FileEndpointModel, (stamp = "20261212",)),
    (MyGdeltArticleListFileEndpointModel, (stamp = "20261212120100.gal.json.gz",)),
    (MyGdeltFrontpageGraphFileEndpointModel, (stamp = "20250601",)),
    (MyGdeltEntityGraphFileEndpointModel, (stamp = "20260631222300",)),
    (MyGdeltWebCharGramsFileEndpointModel, (stamp = "20261212144500", kind = "chargram")),
    (MyGdeltVisualGkgFileEndpointModel, (stamp = "20220222",)),
    (MyGdeltVisualGkgFileEndpointModel, (stamp = "20220222160000", translated = "yes")),

    # a model with no fields takes no key -
    (MyGdeltFrontpageGraphLatestFilesEndpointModel, (stamp = "20250601120000",)),
    (MyGdeltGeographicGraphFileListEndpointModel, (start = DateTime(2026, 1, 1),)),
    (MyGdeltWebNGramsLatestFilesEndpointModel, (kind = "1gram",)),
    (MyGdeltVisualGkgLatestFilesEndpointModel, (translated = true,)),
    (MyGdeltThemesLookupEndpointModel, (query = "TAX",)),
    (MyGdeltGcamCodebookLookupEndpointModel, (language = "eng",)),

    # the file of the Geographic Graph is of a day or of a month -
    (MyGdeltGeographicGraphFileEndpointModel, NamedTuple()),
    (MyGdeltGeographicGraphFileEndpointModel, (date = "2017",)),
    (MyGdeltGeographicGraphFileEndpointModel, (date = "201713",)),
    (MyGdeltGeographicGraphFileEndpointModel, (date = "20261232",)),
    (MyGdeltGeographicGraphFileEndpointModel, (date = "20261201120000",)),

    # a window starts before it ends -
    (MyGdeltWebNGramsFileListEndpointModel, (start = DateTime(2026, 12, 12), stop = DateTime(2026, 12, 11))),
    (MyGdeltWebNGramsFileListEndpointModel, (start = "20261212000000",)),
    (MyGdeltEntityGraphFileListEndpointModel, (start = DateTime(2026, 6, 19), stop = DateTime(2026, 6, 18))),

    # a kind is one of the kinds of the dataset -
    (MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500",)),
    (MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "3gram")),
    (MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "chargram")),
    (MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN", kind = "3gram")),
    (MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "6gram")),
    (MyGdeltRadioNGramsFileEndpointModel, (show = "BBC_World_Service_20200601_000000", kind = "0gram")),

    # a station is letters and digits -
    (MyGdeltTelevisionNGramsFileListEndpointModel, NamedTuple()),
    (MyGdeltTelevisionNGramsFileListEndpointModel, (station = "",)),
    (MyGdeltTelevisionNGramsFileListEndpointModel, (station = "FOX NEWS",)),
    (MyGdeltTelevisionNGramsFileListEndpointModel, (station = "../CNN",)),
    (MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN.1gram", kind = "1gram")),
    (MyGdeltTelevisionNGramsFileEndpointModel, (date = "2024101", station = "CNN", kind = "1gram")),
    (MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", kind = "1gram")),

    # a day is 8 digits that name a real day -
    (MyGdeltTelevisionNGrams2FileListEndpointModel, (date = "202006",)),
    (MyGdeltRadioNGramsFileListEndpointModel, (date = "20200631",)),
    (MyGdeltRadioNGramsFileListEndpointModel, NamedTuple()),

    # a show is an identifier of the Internet Archive: letters, digits, _ - and . -
    (MyGdeltTelevisionNGrams2FileEndpointModel, (show = "", kind = "1gram")),
    (MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ/20200601", kind = "1gram")),
    (MyGdeltRadioNGramsFileEndpointModel, (show = "BBC World Service", kind = "1gram")),
    (MyGdeltRadioNGramsFileEndpointModel, (kind = "1gram",)),
];

"""
    dataset_server(seen::Vector{String}) -> Tuple{HTTP.Server,String}

Start a local server that answers the address of each row of `DATASETS` with
the fixture of the row, and any other request with HTTP `404`. The server adds
the target of each request to `seen`.
"""
function dataset_server(seen::Vector{String})::Tuple{HTTP.Server,String}

    fixtures = Dict{String,String}();
    for row ∈ DATASETS
        fixtures[row.address] = row.fixture;
    end

    function respond(request::HTTP.Request)::HTTP.Response
        push!(seen, request.target);
        if (haskey(fixtures, request.target) == true)
            return HTTP.Response(200, fixture(fixtures[request.target]));
        end
        return HTTP.Response(404, "no such file");
    end

    return start_server(respond);
end

"""
    gz_of(text::String) -> Vector{UInt8}

The bytes of `text`, gzipped the way GDELT packs a file of these datasets.
"""
function gz_of(text::String)::Vector{UInt8}

    return transcode(CodecZlib.GzipCompressor, Vector{UInt8}(text));
end

@testset "the other datasets: build, url, and api of each model" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);
        for row ∈ DATASETS
            @testset "$(row.model)" begin
                model = build(row.model, row.data);
                @test model isa row.model
                @test url(client, model) == base_url * row.address

                table = api(client, model);
                @test last(seen) == row.address
                @test table isa DataFrame
                @test nrow(table) == row.rows
                @test names(table) == row.columns
            end
        end
    finally
        close(server);
    end
end

@testset "the other datasets: the data that a build call refuses" begin

    for (model, data) ∈ REFUSED_DATASETS
        @testset "$(model) $(data)" begin
            @test_throws ArgumentError build(model, data)
        end
    end

    # the url method checks a model again, because a field can change after the build -
    client = GdeltClient();
    model = build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100",));
    model.stamp = "yesterday";
    @test_throws ArgumentError url(client, model)

    station_model = build(MyGdeltTelevisionNGramsFileListEndpointModel, (station = "CNN",));
    station_model.station = "CNN/../x";
    @test_throws ArgumentError url(client, station_model)

    # a model that was never built -
    @test_throws ArgumentError url(client, MyGdeltRadioNGramsFileEndpointModel())
end

@testset "the other datasets: where a model is in the hierarchy" begin

    @test MyGdeltQuotationGraphFileEndpointModel <: GdeltSDK.AbstractGdeltGraphFileEndpointModel
    @test MyGdeltVisualGkgFileEndpointModel <: GdeltSDK.AbstractGdeltGraphFileEndpointModel
    @test MyGdeltRadioNGramsFileEndpointModel <: GdeltSDK.AbstractGdeltGraphFileEndpointModel
    @test MyGdeltWebNGramsFileListEndpointModel <: GdeltSDK.AbstractGdeltFileListEndpointModel
    @test MyGdeltRadioNGramsFileListEndpointModel <: GdeltSDK.AbstractGdeltFileListEndpointModel
    @test MyGdeltThemesLookupEndpointModel <: GdeltSDK.AbstractGdeltLookupEndpointModel
    @test MyGdeltGcamCodebookLookupEndpointModel <: GdeltSDK.AbstractGdeltLookupEndpointModel
end

@testset "a JSON-lines file: one row per line, one column per key" begin

    text = """
    {"date": "2026-12-12T12:01:00Z", "count": 3, "tags": ["a", "b"]}

    {"date": "2026-12-12T12:02:00Z", "count": 4.5, "page": {"title": "t", "lang": null}, "note": null}
    this line is not JSON
    ["a", "list", "is", "not", "a", "row"]
    {"count": 6, "date": null, "note": "last"}
    """;
    table = GdeltSDK._json_lines_table(text);

    # the keys in the order first seen -
    @test names(table) == ["date", "count", "tags", "page", "note"]
    @test nrow(table) == 3
    @test metadata(table, "malformed_rows") == 2

    # a key that a line lacks, and a null, are missing -
    @test isequal(table.date, ["2026-12-12T12:01:00Z", "2026-12-12T12:02:00Z", missing])
    @test eltype(table.date) == Union{Missing,String}
    @test isequal(table.note, [missing, missing, "last"])
    @test ismissing(table.tags[2]) == true
    @test ismissing(table.page[1]) == true

    # a column of whole numbers and other numbers is Float64 -
    @test table.count == [3.0, 4.5, 6.0]
    @test eltype(table.count) == Float64

    # a nested value stays as parsed, with its keys in the order of the line -
    @test table.tags[1] == ["a", "b"]
    @test collect(keys(table.page[2])) == ["title", "lang"]
    @test table.page[2]["title"] == "t"
    @test isnothing(table.page[2]["lang"]) == true

    # a text with no line: a table with no rows and no columns -
    empty_table = GdeltSDK._json_lines_table("");
    @test size(empty_table) == (0, 0)
    @test metadata(empty_table, "malformed_rows") == 0
end

@testset "the graphs: the values of a JSON-lines file" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);

        # the Global Quotation Graph: one row per article, with its quotes -
        quotes = api(client, build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100",)));
        @test quotes.date[1] == "2026-12-12T12:01:32Z"
        @test quotes.lang[1] == "ENGLISH"
        @test eltype(quotes.date) == String
        @test length(quotes.quotes[1]) == 7
        @test collect(keys(quotes.quotes[1][1])) == ["pre", "quote", "post"]
        @test metadata(quotes, "malformed_rows") == 0

        # the Global Difference Graph: a key that only the third line has -
        changes = api(client, build(MyGdeltDifferenceGraphFileEndpointModel, (stamp = "20261212120100",)));
        @test changes.status == ["UNCHANGED_CONTENT", "UNCHANGED_CONTENT", "HTTP_REDIRECT", "UNCHANGED_CONTENT", "UNCHANGED_CONTENT"]
        @test isequal(changes.http_code, [missing, missing, 200, missing, missing])
        @test eltype(changes.http_code) == Union{Missing,Int64}

        # the Global Geographic Graph: whole numbers and other numbers in one column -
        places = api(client, build(MyGdeltGeographicGraphFileEndpointModel, (date = "20261201",)));
        @test places.Lat == [35.0, 35.0, 19.4306, 33.3208, 35.0]
        @test eltype(places.Lat) == Float64
        @test isequal(places.Adm2Code, [missing, missing, "13072", "13221", missing])

        # the Global Entity Graph: one row per article, with its entities -
        entities = api(client, build(MyGdeltEntityGraphFileEndpointModel, (stamp = "20260618222300",)));
        @test entities.score == [-0.5, -0.1, 0.1, 0.2, 0.1]
        @test length(entities.entities[1]) == 110
        @test entities.entities[1][1]["name"] == "Brandon Gill"

        # Web NGrams 3.0, the Article List, and the two other graphs -
        ngrams = api(client, build(MyGdeltWebNGrams3FileEndpointModel, (stamp = "20261212120100",)));
        @test ngrams.ngram[1] == "\$1"
        @test ngrams.pos[1] == 10
        @test eltype(ngrams.pos) == Int64
        articles = api(client, build(MyGdeltArticleListFileEndpointModel, (stamp = "20261212120100",)));
        @test articles.domain[1] == "kafila.org"
        relations = api(client, build(MyGdeltRelationshipGraphFileEndpointModel, (stamp = "20261212120100",)));
        @test relations.verb[1] == "was really"
        metadata_graph = api(client, build(MyGdeltEmbeddedMetadataGraphFileEndpointModel, (stamp = "20261212120100",)));
        @test length(metadata_graph.metatags[1]) == 31
    finally
        close(server);
    end
end

@testset "the tab-delimited files: the columns that hold numbers" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);

        # the Global Frontpage Graph -
        links = api(client, build(MyGdeltFrontpageGraphFileEndpointModel, (stamp = "20250601120000",)));
        @test links.DATE[1] == 20250601120000
        @test links.FromFrontPageURL[1] == "http://endoftheamericandream.com/"
        @test links.LinkID[1] == 0
        @test links.LinkPercentMaxID[1] == 0.0
        @test links.LinkText[1] == "Skip to content"
        @test eltype(links.LinkID) == Union{Missing,Int64}
        @test eltype(links.LinkPercentMaxID) == Union{Missing,Float64}
        @test metadata(links, "malformed_rows") == 0

        # the Web NGrams: words, and character sequences -
        words = api(client, build(MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "1gram")));
        @test words.DATE[1] == 20261212144500
        @test words.LANG[1] == "ALBANIAN"
        @test words.NGRAM[1] == "të"
        @test words.COUNT[1] == 1190
        @test endswith(url(client, build(MyGdeltWebNGramsFileEndpointModel, (stamp = "20261212144500", kind = "2gram"))),
            "/gdeltv3/web/ngrams/20261212144500.2gram.txt.gz")
        characters = api(client, build(MyGdeltWebCharGramsFileEndpointModel, (stamp = "20261212144500",)));
        @test characters.LANG[1] == "Chinese"
        @test characters.CHARLEN[1] == 1
        @test characters.NGRAM[1] == "，"
        @test characters.COUNT[1] == 6152

        # the ngrams of television news: the hour keeps its zeros -
        television = api(client, build(MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN", kind = "1gram")));
        @test television.DATE[1] == 20241010
        @test television.STATION[1] == "CNN"
        @test television.HOUR[1] == "0000"
        @test television.WORD[1] == "the"
        @test television.COUNT[1] == 256
        @test endswith(url(client, build(MyGdeltTelevisionNGramsFileEndpointModel, (date = "20241010", station = "CNN", kind = "2gram"))),
            "/gdeltv3/iatv/ngrams/20241010.CNN.2gram.txt.gz")

        # the ngrams of one show, of television and of radio -
        show = api(client, build(MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "1gram")));
        @test show.STATION[1] == "ALJAZ"
        @test show.COUNT[1] == 94
        @test show.SHOW[1] == "NEWS LIVE - 30"
        @test endswith(url(client, build(MyGdeltTelevisionNGrams2FileEndpointModel, (show = "ALJAZ_20200601_000000_NEWS_LIVE_-_30", kind = "5gram"))),
            "/gdeltv3/iatv/ngramsv2/ALJAZ_20200601_000000_NEWS_LIVE_-_30.5gram.v2.txt.gz")
        radio = api(client, build(MyGdeltRadioNGramsFileEndpointModel, (show = "BBC_World_Service_20200601_000000", kind = "1gram")));
        @test radio.STATION[1] == "BBC World Service"
        @test radio.NGRAM[1] == "the"
        @test radio.COUNT[1] == 110
        @test radio.SHOW[1] == ""
        @test endswith(url(client, build(MyGdeltRadioNGramsFileEndpointModel, (show = "BBC_World_Service_20200601_000000", kind = "5gram"))),
            "/gdeltv3/iaradio/ngrams/BBC_World_Service_20200601_000000.5gram.txt.gz")
    finally
        close(server);
    end
end

@testset "the file lists of the other datasets" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);

        # a list with sizes and hashes -
        latest = api(client, build(MyGdeltFrontpageGraphLatestFilesEndpointModel));
        @test latest.time[1] == DateTime(2026, 12, 12, 15, 0, 0)
        @test latest.name[1] == "20261212150000.LINKS.TXT.gz"
        @test latest.size[1] == 45
        @test latest.md5[1] == "f4169464ee0b56d80e83e263c3dc1c90"

        # a list of addresses alone -
        web = api(client, build(MyGdeltWebNGramsLatestFilesEndpointModel));
        @test web.name == ["20261212151500.1gram.txt.gz", "20261212151500.2gram.txt.gz", "20261212151500.chargram.txt.gz"]
        @test all(ismissing, web.size) == true
        @test all(ismissing, web.md5) == true

        # the Geographic Graph: a file of a month, then a file of each day -
        geographic = api(client, build(MyGdeltGeographicGraphFileListEndpointModel));
        @test geographic.name[1] == "201704.ggg.v1.english.json.gz"
        @test geographic.time[1] == DateTime(2017, 4, 1)
        @test geographic.time[end] == DateTime(2026, 12, 11)
        @test endswith(url(client, build(MyGdeltGeographicGraphFileEndpointModel, (date = "201704",))),
            "/gdeltv3/ggg/201704.ggg.v1.english.json.gz")

        # two long lists, cut to a window -
        seen_before = length(seen);
        window = api(client, build(MyGdeltWebNGramsFileListEndpointModel,
            (start = DateTime(2026, 12, 12, 14, 30, 0), stop = DateTime(2026, 12, 12, 15, 0, 0))));
        @test length(seen) == seen_before + 1
        @test nrow(window) > 0
        @test all(window.time .>= DateTime(2026, 12, 12, 14, 30, 0)) == true
        @test all(window.time .<= DateTime(2026, 12, 12, 15, 0, 0)) == true
        @test nrow(api(client, build(MyGdeltWebNGramsFileListEndpointModel, (stop = DateTime(2019, 1, 1, 0, 30, 0),)))) == 9
        entity_files = api(client, build(MyGdeltEntityGraphFileListEndpointModel, (start = DateTime(2026, 1, 1),)));
        @test nrow(entity_files) == 10
        @test entity_files.name[end] == "20261107050600.geg-gcnlapi.json.gz"

        # the list of one station, newest file first -
        station = api(client, build(MyGdeltTelevisionNGramsFileListEndpointModel, (station = "CNN",)));
        @test station.name[1] == "20241010.CNN.1gram.txt.gz"
        @test station.time[1] == DateTime(2024, 10, 10)
        @test station.name[end] == "20090702.CNN.2gram.txt.gz"

        # the list of one day: a file is named for its show, and its time is the start of the show -
        radio = api(client, build(MyGdeltRadioNGramsFileListEndpointModel, (date = "20200601",)));
        @test radio.name[1] == "BBC_World_Service_20200601_000000.1gram.txt.gz"
        @test radio.time[1] == DateTime(2020, 6, 1, 0, 0, 0)
        @test radio.name[end] == "WRFZ_106_3_FM_20200601_230000.5gram.txt.gz"
        @test radio.time[end] == DateTime(2020, 6, 1, 23, 0, 0)

        # the list of a day of television names itself in its first line -
        television = api(client, build(MyGdeltTelevisionNGrams2FileListEndpointModel, (date = "20200601",)));
        @test television.name[1] == "20200601.txt"
        @test television.name[2] == "ALJAZ_20200601_000000_NEWS_LIVE_-_30.1gram.v2.txt.gz"
        @test television.time[2] == DateTime(2020, 6, 1, 0, 0, 0)
        @test television.time[end] == DateTime(2020, 6, 1, 20, 30, 0)
    finally
        close(server);
    end
end

@testset "the Visual Global Knowledge Graph" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);

        latest = api(client, build(MyGdeltVisualGkgLatestFilesEndpointModel));
        @test latest.name[1] == "20220222160000.imagetags.csv.gz"
        @test latest.size[1] == 30764037

        model = build(MyGdeltVisualGkgFileEndpointModel, (stamp = "20220222160000",));
        @test model.translated == false
        images = api(client, model);
        @test images.DATE[1] == 20220222151700
        @test eltype(images.DATE) == Union{Missing,Int64}
        @test images.DocumentIdentifier[1] == "https://vietgiaitri.com/nu-than-dau-kiem-trong-phim-tuoi-25-tuoi-21-20220222i6325645/"
        @test startswith(images.Labels[1], "Forehead<FIELD>0.9846564<FIELD>/m/025kyy<RECORD>") == true
        @test startswith(images.RawJSON[1], "{ \"responses\"") == true
        @test metadata(images, "malformed_rows") == 0

        # GDELT changed the name of the files twice -
        folder = base_url * "/gdeltv2_cloudvision/";
        address(stamp, translated) = url(client, build(MyGdeltVisualGkgFileEndpointModel, (stamp = stamp, translated = translated)));
        @test address("20160212211500", false) == folder * "20160212211500.imagetags.csv.gz"
        @test address("20160212213000", false) == folder * "20160212213000.imagetagsv1.csv.gz"
        @test address("20161001154500", false) == folder * "20161001154500.imagetagsv1.csv.gz"
        @test address("20161001200000", false) == folder * "20161001200000.imagetags.csv.gz"
        @test address("20160212210000", true) == folder * "20160212210000.translation.imagetags.csv.gz"
        @test address("20160212211500", true) == folder * "20160212211500.translation.imagetagsv1.csv.gz"
        @test address("20161001153000", true) == folder * "20161001153000.translation.imagetagsv1.csv.gz"
    finally
        close(server);
    end

    # a file from before 2016-02-12 has the first 9 columns -
    old_row = join(["20160115120000", "https://example.com/a", "https://example.com/a.jpg", "Sky<FIELD>0.9<FIELD>/m/01bqvp", "", "", "0<FIELD>0<FIELD>0<FIELD>0", "", ""], '\t');
    old_table = process_visual_gkg_file_response_dataframe(MyGdeltVisualGkgFileEndpointModel, gz_of(old_row * "\n" * old_row * "\n"));
    @test names(old_table) == GDELT_VISUAL_GKG_COLUMNS[1:9]
    @test nrow(old_table) == 2
    @test old_table.DATE[1] == 20160115120000
    @test metadata(old_table, "malformed_rows") == 0
end

@testset "the lookup tables" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    try
        client = test_client(base_url);

        themes = api(client, build(MyGdeltThemesLookupEndpointModel));
        @test themes.theme[1:2] == ["TAX_FNCACT", "TAX_ETHNICITY"]
        @test themes.count[1:2] == [999601552, 410780218]
        @test eltype(themes.count) == Union{Missing,Int64}

        # the lines of the table of countries end with a carriage return -
        countries = api(client, build(MyGdeltCountriesLookupEndpointModel));
        @test countries.code[1:2] == ["AF", "AX"]
        @test countries.name[1:2] == ["Afghanistan", "Akrotiri Sovereign Base Area"]

        languages = api(client, build(MyGdeltLanguagesLookupEndpointModel));
        @test languages.code[1:2] == ["afr", "sqi"]
        @test languages.name[1:2] == ["Afrikaans", "Albanian"]

        image_tags = api(client, build(MyGdeltImageTagsLookupEndpointModel));
        @test image_tags.tag[1] == "person"
        @test image_tags.count[1] == 65791693
        web_tags = api(client, build(MyGdeltImageWebTagsLookupEndpointModel));
        @test web_tags.tag[1] == "Image"
        @test web_tags.count[1] == 2198300

        # the GCAM codebook starts with a header row, which is not a row of the table -
        codebook = api(client, build(MyGdeltGcamCodebookLookupEndpointModel));
        @test codebook.Variable[1:2] == ["c1.1", "c1.2"]
        @test codebook.DictionaryID[1] == 1
        @test codebook.DimensionID[2] == 2
        @test codebook.Type[1] == "WORDCOUNT"
        @test codebook.DimensionHumanName[2] == "ECONOMIC/UTILITARIAN"
        @test metadata(codebook, "malformed_rows") == 0
    finally
        close(server);
    end

    # a codebook whose header row GDELT changed is an error, and not a table with wrong names -
    @test_throws GdeltError process_lookup_response_dataframe(MyGdeltGcamCodebookLookupEndpointModel, "Variable\tDictionary\nc1.1\t1\n")

    # bytes that are not valid UTF-8, which the GCAM codebook holds, do not lose a row -
    damaged = String(vcat(Vector{UInt8}("afr\tAfrika"), UInt8[0xe7], Vector{UInt8}("ns\nsqi\tAlbanian\n")));
    languages = process_lookup_response_dataframe(MyGdeltLanguagesLookupEndpointModel, damaged);
    @test languages.name == ["Afrika�ns", "Albanian"]
end

@testset "the other datasets: a damaged file, a file that GDELT does not have, and download" begin

    seen = String[];
    server, base_url = dataset_server(seen);
    directory = mktempdir();
    try
        client = test_client(base_url);

        # a row with another number of fields is left out, and counted -
        rows = "20241010\tCNN\t0000\tthe\t256\n20241010\tCNN\t0000\tto\n20241010\tCNN\t0100\tof\tmany\n";
        table = process_tabbed_file_response_dataframe(MyGdeltTelevisionNGramsFileEndpointModel, gz_of(rows));
        @test nrow(table) == 2
        @test metadata(table, "malformed_rows") == 1
        @test isequal(table.COUNT, [256, missing])

        # a file with no rows, which is what GDELT serves for an hour with no links -
        empty_table = process_tabbed_file_response_dataframe(MyGdeltFrontpageGraphFileEndpointModel, gz_of(""));
        @test nrow(empty_table) == 0
        @test names(empty_table) == GDELT_FRONTPAGE_GRAPH_COLUMNS

        # a stamp with no file -
        failure = try
            api(client, build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120000",)));
        catch exception
            exception
        end
        @test failure isa GdeltError
        @test failure.status == 404
        @test endswith(failure.url, "/gdeltv3/gqg/20261212120000.gqg.json.gz") == true

        # download keeps the file as GDELT sent it -
        path = download(client, build(MyGdeltQuotationGraphFileEndpointModel, (stamp = "20261212120100",)), directory);
        @test path == joinpath(directory, "20261212120100.gqg.json.gz")
        @test read(path) == fixture("gqg.json.gz")
        list_path = download(client, build(MyGdeltRadioNGramsFileListEndpointModel, (date = "20200601",)), directory);
        @test list_path == joinpath(directory, "20200601.txt")
    finally
        close(server);
        rm(directory; recursive = true, force = true);
    end
end
