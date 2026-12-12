# =============================================================================
# GdeltSDK | tests of the GDELT MCP server, the code in gdelt-mcp/
# =============================================================================
# The test/runtests.jl file includes this file. Every test runs offline: a
# tool that calls GDELT calls a server on this machine in its place. The
# helpers fixture(...), start_server(...), and test_client(...) come from
# test/server.jl.
# =============================================================================
using GdeltSDK
import JSON
import HTTP
import DataFrames
import Dates
import TOML

# load the server code. The module is not a package, so we include its file -
include(joinpath(@__DIR__, "..", "gdelt-mcp", "src", "GdeltMCP.jl"));
using .GdeltMCP

# --- HELPERS BELOW HERE ---------------------------------------------------------------------------------------- #
"""
    mcp_server(base_url::String) -> MyMCPServerModel

A server whose tools call `base_url`, a server on this machine, and whose
downloaded files go to a temporary folder.
"""
function mcp_server(base_url::String)::MyMCPServerModel

    configuration = GdeltMCP.server_configuration(test_client(base_url); downloads = mktempdir());
    return build_gdelt_server(configuration);
end

"""
    mcp_request(server::MyMCPServerModel, method::String, params::Dict{String,Any} = Dict{String,Any}()) -> Dict{String,Any}

Send one JSON-RPC request to the server, and return the response message.
"""
function mcp_request(server::MyMCPServerModel, method::String,
    params::Dict{String,Any} = Dict{String,Any}())::Dict{String,Any}

    message = Dict{String,Any}("jsonrpc" => "2.0", "id" => 1, "method" => method, "params" => params);
    return process_message(server, JSON.json(message));
end

"""
    mcp_call(server::MyMCPServerModel, name::String, arguments::Dict{String,Any} = Dict{String,Any}()) -> Tuple{Bool,Any}

Call one tool. Returns whether the call failed, and what the tool returned:
the result of the tool, or the text of the error of a call that failed.
"""
function mcp_call(server::MyMCPServerModel, name::String,
    arguments::Dict{String,Any} = Dict{String,Any}())::Tuple{Bool,Any}

    params = Dict{String,Any}("name" => name, "arguments" => arguments);
    response = mcp_request(server, "tools/call", params);
    result = response["result"];
    if (result["isError"] == true)
        return (true, result["content"][1]["text"]);
    end

    return (false, result["structuredContent"]);
end

"""
    numbered_rows(count::Int) -> Vector{Dict{String,Any}}

A list of `count` rows, each with its number under `"n"`.
"""
function numbered_rows(count::Int)::Vector{Dict{String,Any}}

    rows = Vector{Dict{String,Any}}();
    for i ∈ 1:count
        push!(rows, Dict{String,Any}("n" => i));
    end

    return rows;
end
"""
    gdelt_stand_in(request::HTTP.Request) -> HTTP.Response

The answer of a server on this machine that stands in for GDELT: the saved
GDELT response of the endpoint that the request names, or HTTP `404`.
"""
function gdelt_stand_in(request::HTTP.Request)::HTTP.Response

    target = String(request.target);

    # the query APIs: the path names the API, and the mode names the endpoint -
    modes = [("/api/v2/doc/doc", "mode=artlist", "doc_artlist.json"),
        ("/api/v2/doc/doc", "mode=timelinevol&", "doc_timelinevol.json"),
        ("/api/v2/doc/doc", "mode=timelinetone", "doc_timelinetone.json"),
        ("/api/v2/doc/doc", "mode=tonechart", "doc_tonechart.json"),
        ("/api/v2/context/context", "mode=artlist", "context_artlist.json"),
        ("/api/v2/tv/tv", "mode=clipgallery", "tv_clipgallery.json"),
        ("/api/v2/tv/tv", "mode=stationdetails", "tv_stationdetails.json")];
    for (path, mode, name) ∈ modes
        if (startswith(target, path * "?") == true && occursin(mode, target) == true)
            return HTTP.Response(200, fixture(name));
        end
    end

    # the files and the lookup table: the end of the path names the file -
    files = [("/gdeltv2/lastupdate.txt", "lastupdate.txt"), (".export.CSV.zip", "v2_events.zip"),
        (".mentions.CSV.zip", "v2_mentions.zip"), (".gkg.csv.zip", "v2_gkg.zip"),
        ("/api/v2/guides/LOOKUP-GKGTHEMES.TXT", "lookup_gkgthemes.txt"),
        ("/gdeltv2/masterfilelist.txt", "masterfilelist.txt")];
    for (ending, name) ∈ files
        if (endswith(target, ending) == true)
            return HTTP.Response(200, fixture(name));
        end
    end

    return HTTP.Response(404, "the stand-in for GDELT has no file for $(target)");
end

"""
    mcp_gdelt() -> Tuple{HTTP.Server,MyMCPServerModel,Vector{String}}

Start a server on this machine that stands in for GDELT, and build an MCP
server whose tools call it.

### Returns
- `Tuple{HTTP.Server,MyMCPServerModel,Vector{String}}`: the stand-in, which the caller closes with `close(...)`, the MCP server, and the list of the targets that the stand-in was asked for, which grows with each request.
"""
function mcp_gdelt()::Tuple{HTTP.Server,MyMCPServerModel,Vector{String}}

    asked = String[];
    function respond(request::HTTP.Request)::HTTP.Response
        push!(asked, String(request.target));
        return gdelt_stand_in(request);
    end
    (stand_in, base_url) = start_server(respond);

    return (stand_in, mcp_server(base_url), asked);
end
# --- HELPERS ABOVE HERE ---------------------------------------------------------------------------------------- #

@testset "The GDELT MCP server" begin

    # no test of the protocol calls a tool, so the address of the client is never asked -
    nowhere = "http://127.0.0.1:9";

    # ----------------------------------------------------------------- the protocol
    @testset "the server answers the handshake of both protocol versions" begin
        server = mcp_server(nowhere);

        # the older version: initialize names the version, the tools capability, and the server -
        response = mcp_request(server, "initialize");
        @test response["result"]["protocolVersion"] == "2025-06-18"
        @test haskey(response["result"]["capabilities"], "tools") == true
        @test response["result"]["serverInfo"]["name"] == "gdelt"
        @test occursin("GDELT", response["result"]["instructions"]) == true

        # the newer version: server/discover lists the versions -
        response = mcp_request(server, "server/discover");
        @test response["result"]["supportedVersions"] == ["2026-07-28"]
        @test response["result"]["resultType"] == "complete"

        # a request that names a version the server does not have is refused -
        meta = Dict{String,Any}("io.modelcontextprotocol/protocolVersion" => "1999-01-01");
        response = mcp_request(server, "tools/list", Dict{String,Any}("_meta" => meta));
        @test response["error"]["code"] == -32022
    end

    @testset "the server answers a ping, and stays silent on a notification" begin
        server = mcp_server(nowhere);
        @test mcp_request(server, "ping")["result"]["resultType"] == "complete"
        notification = """{"jsonrpc":"2.0","method":"notifications/initialized"}""";
        @test isnothing(process_message(server, notification)) == true
    end

    @testset "a message the server cannot read gets a protocol error" begin
        server = mcp_server(nowhere);
        @test process_message(server, "not json")["error"]["code"] == -32700
        @test process_message(server, "[1, 2]")["error"]["code"] == -32600
        @test process_message(server, """{"id":1,"method":"ping"}""")["error"]["code"] == -32600
        @test process_message(server, """{"jsonrpc":"2.0","id":true,"method":"ping"}""")["error"]["code"] == -32600
        @test mcp_request(server, "no/such/method")["error"]["code"] == -32601
        @test mcp_request(server, "tools/call", Dict{String,Any}("name" => "no_such_tool"))["error"]["code"] == -32602
        @test mcp_request(server, "tools/call")["error"]["code"] == -32602
    end

    @testset "serve reads one message per line and writes one response per line" begin
        server = mcp_server(nowhere);
        input = IOBuffer("""{"jsonrpc":"2.0","id":1,"method":"ping"}\n\n{"jsonrpc":"2.0","method":"notifications/initialized"}\nnot json\n{"jsonrpc":"2.0","id":"b","method":"tools/list"}\n""");
        output = IOBuffer();
        serve(server; input = input, output = output);
        lines = split(strip(String(take!(output))), "\n");

        # the line that is not JSON gets an error, and the server reads the line after it -
        @test length(lines) == 3
        @test JSON.parse(lines[1])["id"] == 1
        @test JSON.parse(lines[2])["error"]["code"] == -32700
        @test JSON.parse(lines[3])["id"] == "b"
    end

    # ----------------------------------------------------------------- what every tool needs
    @testset "a long list of rows comes back in blocks" begin

        # 700 rows: the first block holds 300 rows, and says where the next block starts -
        rows = numbered_rows(700);
        block = GdeltMCP._block(rows, "rows", 1);
        @test block["count"] == 300
        @test block["total_rows"] == 700
        @test block["truncated"] == true
        @test block["next_first_row"] == 301
        @test occursin("first_row = 301", block["advice"]) == true
        @test block["rows"][1]["n"] == 1

        # the last block is not truncated -
        block = GdeltMCP._block(rows, "rows", 601);
        @test block["count"] == 100
        @test block["truncated"] == false
        @test haskey(block, "next_first_row") == false
        @test block["rows"][100]["n"] == 700

        # a block that would start after the last row is an error that names first_row -
        @test_throws ArgumentError GdeltMCP._block(rows, "rows", 701)
        message = "";
        try
            GdeltMCP._block(rows, "rows", 701);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin("first_row is 701", message) == true

        # rows with long text: the block ends before 50,000 characters of JSON text, and holds at least one row -
        long_rows = Vector{Dict{String,Any}}();
        for i ∈ 1:10
            push!(long_rows, Dict{String,Any}("text" => repeat("x", 20000)));
        end
        block = GdeltMCP._block(long_rows, "rows", 1);
        @test block["count"] == 2
        @test block["next_first_row"] == 3
        huge_rows = [Dict{String,Any}("text" => repeat("x", 60000))];
        @test GdeltMCP._block(huge_rows, "rows", 1)["count"] == 1

        # an empty table is one empty block -
        block = GdeltMCP._block(Vector{Dict{String,Any}}(), "rows", 1);
        @test block["count"] == 0
        @test block["truncated"] == false
    end

    @testset "an argument of the wrong kind is refused by name" begin

        # a whole number, inside its limits -
        arguments = Dict{String,Any}("maxrecords" => 10, "first_row" => 0, "word" => "ten", "half" => 2.5);
        @test GdeltMCP._integer_argument(arguments, "maxrecords", 1, 250) == 10
        @test isnothing(GdeltMCP._integer_argument(arguments, "absent", 1, 250)) == true
        @test GdeltMCP._integer_argument(arguments, "absent", 1, 250; default = 7) == 7
        for name ∈ ["first_row", "word", "half"]
            message = "";
            try
                GdeltMCP._integer_argument(arguments, name, 1, 250);
            catch exception
                message = sprint(showerror, exception);
            end
            @test occursin(name, message) == true
        end
        @test_throws ArgumentError GdeltMCP._integer_argument(arguments, "absent", 1, 250; required = true)

        # the first row of a block is 1 or more -
        @test GdeltMCP._first_row_argument(Dict{String,Any}()) == 1
        @test GdeltMCP._first_row_argument(Dict{String,Any}("first_row" => 301)) == 301
        @test_throws ArgumentError GdeltMCP._first_row_argument(Dict{String,Any}("first_row" => 0))

        # text, a yes-or-no value, and a choice -
        @test GdeltMCP._text_argument(Dict{String,Any}("query" => "inflation"), "query"; required = true) == "inflation"
        @test_throws ArgumentError GdeltMCP._text_argument(Dict{String,Any}("query" => 5), "query")
        @test_throws ArgumentError GdeltMCP._text_argument(Dict{String,Any}(), "query"; required = true)
        @test GdeltMCP._boolean_argument(Dict{String,Any}("translated" => true), "translated") == true
        @test_throws ArgumentError GdeltMCP._boolean_argument(Dict{String,Any}("translated" => "yes"), "translated")
        @test GdeltMCP._choice_argument(Dict{String,Any}("area" => "doc"), "area", ["doc", "file"]) == "doc"
        @test_throws ArgumentError GdeltMCP._choice_argument(Dict{String,Any}("area" => "tv"), "area", ["doc", "file"])

        # a name that the tool does not have -
        @test isnothing(GdeltMCP._check_argument_names(Dict{String,Any}("query" => "x"), ["query", "first_row"])) == true
        message = "";
        try
            GdeltMCP._check_argument_names(Dict{String,Any}("colour" => "red"), ["query", "first_row"]);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin("colour", message) == true
    end

    @testset "a table becomes rows that JSON can hold" begin
        df = DataFrames.DataFrame(name = ["a", "b"], value = Union{Missing,Float64}[1.5, missing],
            when = [Dates.DateTime(2026, 12, 12, 20, 15), Dates.DateTime(2026, 12, 12, 20, 30)]);
        rows = GdeltMCP._rows(df);
        @test length(rows) == 2
        @test rows[1]["name"] == "a"
        @test rows[1]["value"] == 1.5
        @test isnothing(rows[2]["value"]) == true
        @test rows[1]["when"] == "2026-12-12T20:15:00"
        @test JSON.parse(JSON.json(rows))[2]["name"] == "b"
    end

    # ----------------------------------------------------------------- the endpoints of the SDK
    @testset "the server lists every endpoint of the SDK, with its path and its fields" begin
        registry = GdeltMCP.endpoint_registry();

        # one entry for each endpoint model that the SDK exports -
        exported = 0;
        for name ∈ names(GdeltSDK)
            value = getfield(GdeltSDK, name);
            if (isa(value, Type) == true && isabstracttype(value) == false && value <: GdeltSDK.AbstractGdeltEndpointModel)
                exported = exported + 1;
                short = replace(string(name), "MyGdelt" => "", "EndpointModel" => "");
                @test haskey(registry, short) == true
                @test registry[short]["type"] == value
            end
        end
        @test exported == 80
        @test length(registry) == 80

        # every entry says where the endpoint is and what it returns, and describes each field -
        areas = Dict{String,Int}();
        for (name, entry) ∈ registry
            @test entry["name"] == name
            @test startswith(entry["path"], "/") == true
            @test occursin(" ", entry["path"]) == false
            @test isempty(entry["summary"]) == false
            @test startswith(entry["summary"], "Endpoint model") == false
            @test occursin("@ref", entry["summary"]) == false
            areas[entry["area"]] = get(areas, entry["area"], 0) + 1;
            for field ∈ entry["fields"]
                @test isempty(field["description"]) == false
                @test occursin("@ref", field["description"]) == false
                @test occursin("`nothing`", field["description"]) == false
                @test occursin("Optional;", field["description"]) == false
                @test (field["schema"]["type"] in ["string", "integer", "boolean"]) == true
            end
        end
        @test areas == Dict("doc" => 13, "context" => 1, "television" => 25, "geo" => 1, "filelist" => 13,
            "file" => 21, "lookup" => 6)

        # a field that cannot be nothing is required, unless the field has a default -
        entry = registry["DocArticleList"];
        @test entry["path"] == "/api/v2/doc/doc"
        @test entry["area"] == "doc"
        @test occursin("news articles", entry["summary"]) == true
        fields = Dict{String,Any}();
        for field ∈ entry["fields"]
            fields[field["name"]] = field;
        end
        @test fields["query"]["required"] == true
        @test fields["query"]["schema"]["type"] == "string"
        @test fields["maxrecords"]["required"] == false
        @test fields["maxrecords"]["schema"]["type"] == "integer"
        @test occursin("250", fields["maxrecords"]["description"]) == true
        entry = registry["GkgFile"];
        @test entry["path"] == "/gdeltv2/<stamp>.gkg.csv.zip"
        @test occursin("The columns are `GDELT_GKG_COLUMNS`.", entry["summary"]) == true

        # the sentence of the SDK about `nothing` is left out, or says what a call that leaves the argument out gets -
        fields = Dict{String,Any}();
        for field ∈ registry["ContextArticleList"]["fields"]
            fields[field["name"]] = field;
        end
        @test fields["isquote"]["description"] == "The value `true` returns only the sentences that hold a quotation mark. " *
            "The request then carries `isquote=1`."
        @test fields["isquote"]["required"] == false
        fields = Dict{String,Any}();
        for field ∈ registry["MasterFileList"]["fields"]
            fields[field["name"]] = field;
        end
        @test occursin("A call that leaves it out keeps the files up to the newest one.", fields["stop"]["description"]) == true

        # GDELT limits the requests to the host of its query APIs. The lookup tables have a path under /api/,
        # and the SDK reads them from the host of the files, which GDELT does not limit -
        limited = Dict{String,Bool}("doc" => true, "context" => true, "television" => true, "geo" => true,
            "filelist" => false, "file" => false, "lookup" => false);
        client = GdeltSDK.GdeltClient();
        for (name, entry) ∈ registry
            @test entry["limited"] == limited[entry["area"]]
        end
        @test registry["ThemesLookup"]["limited"] == false
        @test startswith(GdeltSDK.url(client, GdeltSDK.build(GdeltSDK.MyGdeltThemesLookupEndpointModel)), client.data_base_url) == true
        @test startswith(GdeltSDK.url(client, GdeltSDK.build(GdeltSDK.MyGdeltTelevisionStationDetailsEndpointModel)), client.api_base_url) == true
        @test entry["area"] == "file"
        @test entry["limited"] == false
        @test entry["fields"][1]["name"] == "stamp"
        @test entry["fields"][1]["required"] == true
        @test entry["fields"][2]["name"] == "translated"
        @test entry["fields"][2]["required"] == false
        @test entry["fields"][2]["schema"]["type"] == "boolean"

        # a time is text in a tool call -
        entry = registry["MasterFileList"];
        @test entry["fields"][2]["name"] == "start"
        @test entry["fields"][2]["schema"]["type"] == "string"
        @test occursin("2026-12-01T00:00:00", entry["fields"][2]["description"]) == true
        model = GdeltMCP._endpoint_model(entry, Dict{String,Any}("start" => "2026-12-01T00:00:00", "stop" => "2026-12-02"));
        @test model.start == Dates.DateTime(2026, 12, 1)
        @test model.stop == Dates.DateTime(2026, 12, 2)
        @test_throws ArgumentError GdeltMCP._endpoint_model(entry, Dict{String,Any}("start" => "yesterday"))

        # an argument that is null is left out, and an argument that is not a field is refused by name -
        entry = registry["DocArticleList"];
        model = GdeltMCP._endpoint_model(entry, Dict{String,Any}("query" => "inflation", "timespan" => nothing));
        @test model.query == "inflation"
        @test isnothing(model.timespan) == true
        message = "";
        try
            GdeltMCP._endpoint_model(entry, Dict{String,Any}("query" => "inflation", "colour" => "red"));
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin("colour", message) == true
        @test occursin("maxrecords", message) == true
    end

    @testset "list_endpoints and describe_endpoint" begin
        server = mcp_server(nowhere);

        (failed, result) = mcp_call(server, "list_endpoints");
        @test failed == false
        @test result["total_rows"] == 80
        @test issorted([row["name"] for row ∈ result["endpoints"]]) == true
        @test haskey(result["endpoints"][1], "type") == false

        (failed, result) = mcp_call(server, "list_endpoints", Dict{String,Any}("area" => "doc"));
        @test result["total_rows"] == 13
        @test ("DocArticleList" in [row["name"] for row ∈ result["endpoints"]]) == true
        (failed, result) = mcp_call(server, "list_endpoints", Dict{String,Any}("contains" => "mentions"));
        @test ("MentionsFile" in [row["name"] for row ∈ result["endpoints"]]) == true
        @test result["total_rows"] < 80
        (failed, text) = mcp_call(server, "list_endpoints", Dict{String,Any}("area" => "sports"));
        @test failed == true
        @test occursin("area", text) == true

        (failed, result) = mcp_call(server, "describe_endpoint", Dict{String,Any}("endpoint" => "DocArticleList"));
        @test failed == false
        @test result["name"] == "DocArticleList"
        @test result["call_with"] == "read_endpoint"
        described = Dict{String,Any}();
        for argument ∈ result["arguments"]
            described[argument["name"]] = argument;
        end
        @test described["query"]["required"] == true
        @test described["maxrecords"]["required"] == false
        @test described["maxrecords"]["type"] == "integer"
        @test isempty(described["sort"]["description"]) == false

        # the name of the model works too, and a name that no endpoint has is an error that says where to look -
        (failed, result) = mcp_call(server, "describe_endpoint",
            Dict{String,Any}("endpoint" => "MyGdeltDocArticleListEndpointModel"));
        @test result["name"] == "DocArticleList"
        (failed, text) = mcp_call(server, "describe_endpoint", Dict{String,Any}("endpoint" => "Nope"));
        @test failed == true
        @test occursin("list_endpoints", text) == true
    end

    @testset "read_endpoint calls an endpoint, and returns its rows" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            (failed, result) = mcp_call(server, "read_endpoint", Dict{String,Any}("endpoint" => "DocArticleList",
                "arguments" => Dict{String,Any}("query" => "inflation", "maxrecords" => 10)));
            @test failed == false
            @test result["endpoint"] == "DocArticleList"
            @test result["count"] == result["total_rows"]
            @test result["count"] > 0
            @test haskey(result["rows"][1], "url") == true
            @test haskey(result["rows"][1], "title") == true
            @test length(asked) == 1
            @test occursin("maxrecords=10", asked[1]) == true

            # an argument of the wrong kind, a first row before the first, and a name that the endpoint
            # does not have are each refused by name, with no request to GDELT -
            for (arguments, word) ∈ [(Dict{String,Any}("query" => "inflation", "maxrecords" => "ten"), "maxrecords"),
                (Dict{String,Any}("query" => "inflation", "colour" => "red"), "colour")]
                (failed, text) = mcp_call(server, "read_endpoint", Dict{String,Any}("endpoint" => "DocArticleList",
                    "arguments" => arguments));
                @test failed == true
                @test occursin(word, text) == true
            end
            (failed, text) = mcp_call(server, "read_endpoint", Dict{String,Any}("endpoint" => "DocArticleList",
                "arguments" => Dict{String,Any}("query" => "inflation"), "first_row" => 0));
            @test failed == true
            @test occursin("first_row", text) == true
            (failed, text) = mcp_call(server, "read_endpoint", Dict{String,Any}("endpoint" => "DocArticleList",
                "arguments" => Dict{String,Any}("query" => "inflation"), "colour" => "red"));
            @test failed == true
            @test occursin("colour", text) == true
            @test length(asked) == 1
        finally
            close(stand_in);
        end
    end

    @testset "the next block of a table needs no second request to GDELT" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            call = Dict{String,Any}("endpoint" => "ThemesLookup");
            (failed, first_block) = mcp_call(server, "read_endpoint", call);
            @test failed == false
            @test first_block["total_rows"] == 5
            call["first_row"] = 2;
            (failed, second_block) = mcp_call(server, "read_endpoint", call);
            @test failed == false
            @test second_block["first_row"] == 2
            @test second_block["count"] == 4
            @test second_block["rows"][1] == first_block["rows"][2]
            @test length(asked) == 1

            # the server keeps 8 tables: the ninth request drops the oldest -
            configuration = server.configuration;
            @test length(configuration["tables"]) == 1
            for i ∈ 1:8
                GdeltMCP._keep_table!(configuration, "http://x/$(i)", DataFrames.DataFrame(n = [i]));
            end
            @test length(configuration["tables"]) == 8
            themes_address = GdeltSDK.url(configuration["client"], GdeltSDK.build(GdeltSDK.MyGdeltThemesLookupEndpointModel));
            @test isnothing(GdeltMCP._kept_table(configuration, themes_address)) == true
            @test GdeltMCP._kept_table(configuration, "http://x/8").n == [8]

            # a table that is older than 15 minutes is asked for again -
            (address, kept_time, table) = configuration["tables"][8];
            configuration["tables"][8] = (address, kept_time - 901.0, table);
            @test isnothing(GdeltMCP._kept_table(configuration, "http://x/8")) == true
            @test length(configuration["tables"]) == 7
        finally
            close(stand_in);
        end
    end

    @testset "GDELT limits requests: the tool error says to call again later" begin
        function limited(request::HTTP.Request)::HTTP.Response
            return HTTP.Response(429, "Please limit requests to one every 5 seconds");
        end
        (stand_in, base_url) = start_server(limited);
        try
            server = mcp_server(base_url);
            (failed, text) = quietly(() -> mcp_call(server, "read_endpoint", Dict{String,Any}(
                "endpoint" => "DocArticleList", "arguments" => Dict{String,Any}("query" => "inflation"))));
            @test failed == true
            @test text == "GDELT is limiting requests from this computer (HTTP 429). Call the tool again in a few minutes."

            # the server keeps running -
            @test mcp_request(server, "ping")["result"]["resultType"] == "complete"
        finally
            close(stand_in);
        end

        # any other failure is its own message -
        server = mcp_server(nowhere);
        (failed, text) = quietly(() -> mcp_call(server, "read_endpoint", Dict{String,Any}("endpoint" => "ThemesLookup")));
        @test failed == true
        @test occursin("no response", text) == true
    end

    @testset "download_data saves a table to a CSV file in the downloads folder" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            downloads = server.configuration["downloads"];
            call = Dict{String,Any}("endpoint" => "GkgFile", "arguments" => Dict{String,Any}("stamp" => "20261212144500"),
                "file_name" => "../../x");
            (failed, result) = mcp_call(server, "download_data", call);
            @test failed == false
            @test result["endpoint"] == "GkgFile"
            @test dirname(result["path"]) == downloads
            @test occursin(r"^______x-\d{8}-\d{6}\.csv$", basename(result["path"])) == true
            @test readdir(downloads) == [basename(result["path"])]
            @test result["rows"] > 5
            @test length(result["first_rows"]) == 5
            @test result["columns"] == GdeltSDK.GDELT_GKG_COLUMNS
            lines = readlines(result["path"]);
            @test startswith(lines[1], "GKGRECORDID,") == true

            # the first rows show at most 200 characters of a value, followed by the mark "…". The file holds
            # every character -
            longest = 0;
            for row ∈ result["first_rows"]
                for (column, value) ∈ row
                    if (isa(value, AbstractString) == true)
                        longest = max(longest, length(value));
                    end
                end
            end
            @test longest == 201
            @test endswith(result["first_rows"][1]["GCAM"], "…") == true
            @test length(JSON.json(result)) < 30000
            @test maximum(length.(lines)) > 2000

            # a second download of the same table writes a second file, and asks GDELT for nothing -
            (failed, second) = mcp_call(server, "download_data", call);
            @test failed == false
            @test second["path"] != result["path"]
            @test length(readdir(downloads)) == 2
            @test read(second["path"]) == read(result["path"])
            @test length(asked) == 1

            # without a file name, the file is named for the endpoint -
            (failed, result) = mcp_call(server, "download_data", Dict{String,Any}("endpoint" => "ThemesLookup"));
            @test startswith(basename(result["path"]), "themeslookup-") == true
            @test result["rows"] == 5
            @test length(result["first_rows"]) == 5
        finally
            close(stand_in);
        end
    end

    # ----------------------------------------------------------------- the tools named for a task
    @testset "tools/list names every tool with a description and an object schema" begin
        server = mcp_server(nowhere);
        tools = mcp_request(server, "tools/list")["result"]["tools"];
        tool_names = String[];
        for tool ∈ tools
            push!(tool_names, tool["name"]);
            @test isempty(tool["description"]) == false
            @test tool["inputSchema"]["type"] == "object"
            @test tool["inputSchema"]["additionalProperties"] == false
            @test occursin(r"^[a-z_]+$", tool["name"]) == true
            for (name, property) ∈ tool["inputSchema"]["properties"]
                @test isempty(property["description"]) == false
            end
        end
        @test tool_names == ["describe_endpoint", "download_data", "get_coverage_timeline", "get_events", "get_gkg",
            "get_latest_files", "get_mentions", "get_tone_chart", "get_tone_timeline", "list_endpoints",
            "list_television_stations", "read_endpoint", "search_articles", "search_sentences", "search_television",
            "search_themes"]

        # a tool that reads one endpoint takes the fields of the endpoint, and first_row -
        schemas = Dict{String,Any}();
        for tool ∈ tools
            schemas[tool["name"]] = tool["inputSchema"];
        end
        @test schemas["search_articles"]["required"] == ["query"]
        @test sort(collect(keys(schemas["search_articles"]["properties"]))) ==
            ["enddatetime", "first_row", "maxrecords", "query", "sort", "startdatetime", "timespan"]
        @test sort(collect(keys(schemas["list_television_stations"]["properties"]))) == ["first_row"]
        @test schemas["get_gkg"]["required"] == String[]
        @test schemas["get_gkg"]["properties"]["columns"]["type"] == "array"
        @test schemas["search_themes"]["required"] == ["word"]

        # the instructions name the tools that a language model starts with -
        instructions = mcp_request(server, "initialize")["result"]["instructions"];
        for word ∈ ["search_articles", "get_gkg", "search_themes", "list_endpoints", "download_data", "first_row", "429"]
            @test occursin(word, instructions) == true
        end
    end

    @testset "the news and television tools return the rows of their endpoint" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            query = Dict{String,Any}("query" => "inflation");
            for (tool, key, column, mode) ∈ [("search_articles", "articles", "title", "/api/v2/doc/doc?query=inflation&mode=artlist"),
                ("get_coverage_timeline", "points", "value", "mode=timelinevol&"),
                ("get_tone_timeline", "points", "value", "mode=timelinetone"),
                ("get_tone_chart", "bins", "count", "mode=tonechart"),
                ("search_sentences", "sentences", "sentence", "/api/v2/context/context?"),
                ("search_television", "clips", "snippet", "/api/v2/tv/tv?query=inflation&mode=clipgallery"),
                ("list_television_stations", "stations", "StationID", "mode=stationdetails")]
                arguments = query;
                if (tool == "list_television_stations")
                    arguments = Dict{String,Any}();
                end
                (failed, result) = mcp_call(server, tool, arguments);
                @test failed == false
                @test result["count"] > 0
                @test haskey(result[key][1], column) == true
                @test occursin(mode, asked[end]) == true
            end
            @test length(asked) == 7

            # the arguments of a tool are the fields of its endpoint: a field goes into the request, and a name
            # that the endpoint does not have is refused -
            (failed, result) = mcp_call(server, "search_articles", Dict{String,Any}("query" => "inflation",
                "timespan" => "1d", "maxrecords" => 5, "sort" => "datedesc"));
            @test failed == false
            @test occursin("timespan=1d", asked[end]) == true
            @test occursin("maxrecords=5", asked[end]) == true
            @test occursin("sort=datedesc", asked[end]) == true
            (failed, text) = mcp_call(server, "search_articles", Dict{String,Any}("query" => "inflation", "limit" => 5));
            @test failed == true
            @test occursin("limit", text) == true
            (failed, text) = mcp_call(server, "search_articles");
            @test failed == true
            @test occursin("query", text) == true
            @test length(asked) == 8

            # the station list is long, and comes in blocks from the table that the server keeps -
            (failed, result) = mcp_call(server, "list_television_stations", Dict{String,Any}("first_row" => 150));
            @test result["count"] == 10
            @test result["total_rows"] == 159
            @test length(asked) == 8
        finally
            close(stand_in);
        end
    end

    @testset "the file tools read the newest file, or the file of a stamp" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            (failed, result) = mcp_call(server, "get_latest_files");
            @test failed == false
            @test result["count"] == 3
            @test result["files"][3]["name"] == "20261212144500.gkg.csv.zip"
            @test asked == ["/gdeltv2/lastupdate.txt"]

            # without a stamp, the tool reads the list of the newest files, and then the file that the list names -
            empty!(server.configuration["tables"]);
            empty!(asked);
            (failed, result) = mcp_call(server, "get_gkg");
            @test failed == false
            @test asked == ["/gdeltv2/lastupdate.txt", "/gdeltv2/20261212144500.gkg.csv.zip"]
            @test result["stamp"] == "20261212144500"
            @test result["total_rows"] == 6
            @test result["columns"] == GdeltSDK.GDELT_GKG_COLUMNS
            @test haskey(result["records"][1], "GKGRECORDID") == true
            @test length(result["records"][1]) == 27

            # with a stamp, the tool reads the file of the stamp -
            for (tool, key, ending, columns) ∈ [("get_events", "events", ".export.CSV.zip", 61),
                ("get_mentions", "mentions", ".mentions.CSV.zip", 16), ("get_gkg", "records", ".gkg.csv.zip", 27)]
                (failed, result) = mcp_call(server, tool, Dict{String,Any}("stamp" => "20261212141500"));
                @test failed == false
                @test result["stamp"] == "20261212141500"
                @test result["count"] > 0
                @test length(result[key][1]) == columns
                @test asked[end] == "/gdeltv2/20261212141500$(ending)"
            end
            (failed, result) = mcp_call(server, "get_events", Dict{String,Any}("stamp" => "20261212141500", "translated" => true));
            @test asked[end] == "/gdeltv2/20261212141500.translation.export.CSV.zip"

            # the columns argument keeps the named columns, in the order of the call -
            requests = length(asked);
            (failed, result) = mcp_call(server, "get_gkg", Dict{String,Any}("stamp" => "20261212141500",
                "columns" => ["V2Themes", "DocumentIdentifier"]));
            @test failed == false
            @test sort(collect(keys(result["records"][1]))) == ["DocumentIdentifier", "V2Themes"]
            @test result["columns"] == GdeltSDK.GDELT_GKG_COLUMNS
            @test length(asked) == requests

            # a column that the table does not have, a stamp that is not 14 digits, and columns that are not
            # a list of names are each refused by name -
            for (arguments, word) ∈ [(Dict{String,Any}("stamp" => "20261212141500", "columns" => ["nope"]), "nope"),
                (Dict{String,Any}("stamp" => "2026"), "stamp"),
                (Dict{String,Any}("stamp" => "20261212141500", "columns" => "V2Themes"), "columns"),
                (Dict{String,Any}("stamp" => "20261212141500", "columns" => [1]), "columns"),
                (Dict{String,Any}("stamp" => "20261212141500", "colour" => "red"), "colour")]
                (failed, text) = mcp_call(server, "get_gkg", arguments);
                @test failed == true
                @test occursin(word, text) == true
            end
            @test length(asked) == requests
        finally
            close(stand_in);
        end
    end

    @testset "search_themes finds the theme codes that hold a word" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            (failed, result) = mcp_call(server, "search_themes", Dict{String,Any}("word" => "tax"));
            @test failed == false
            @test [row["theme"] for row ∈ result["themes"]] == ["TAX_FNCACT", "TAX_ETHNICITY", "TAX_WORLDLANGUAGES"]
            @test result["themes"][1]["count"] == 999601552

            # a second word reads the table that the server keeps -
            (failed, result) = mcp_call(server, "search_themes", Dict{String,Any}("word" => "Policy"));
            @test [row["theme"] for row ∈ result["themes"]] == ["EPU_POLICY"]
            (failed, result) = mcp_call(server, "search_themes", Dict{String,Any}("word" => "zzz"));
            @test failed == false
            @test result["count"] == 0
            @test length(asked) == 1

            (failed, text) = mcp_call(server, "search_themes");
            @test failed == true
            @test occursin("word", text) == true
        finally
            close(stand_in);
        end
    end

    @testset "the list of the newest files is kept for one minute" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            configuration = server.configuration;
            mcp_call(server, "get_latest_files");
            mcp_call(server, "get_latest_files");
            @test length(asked) == 1

            # 61 seconds later the list is asked for again, and the table of a file is not -
            mcp_call(server, "get_gkg", Dict{String,Any}("stamp" => "20261212141500"));
            @test length(asked) == 2
            for i ∈ eachindex(configuration["tables"])
                (address, kept_time, table) = configuration["tables"][i];
                configuration["tables"][i] = (address, kept_time - 61.0, table);
            end
            mcp_call(server, "get_latest_files");
            @test length(asked) == 3
            mcp_call(server, "get_gkg", Dict{String,Any}("stamp" => "20261212141500"));
            @test length(asked) == 3
        finally
            close(stand_in);
        end
    end

    # ----------------------------------------------------------------- the program that a host starts
    @testset "the downloads folder is gdelt-mcp/downloads, or the folder that GDELT_MCP_DOWNLOADS names" begin
        root = mktempdir();
        other = mktempdir();
        withenv("GDELT_MCP_DOWNLOADS" => nothing) do
            @test downloads_path(root) == joinpath(root, "downloads")
        end
        withenv("GDELT_MCP_DOWNLOADS" => "") do
            @test downloads_path(root) == joinpath(root, "downloads")
        end
        withenv("GDELT_MCP_DOWNLOADS" => other) do
            @test downloads_path(root) == other
        end
    end

    @testset "server.jl speaks MCP on its standard output, and nothing else" begin

        # start the server as a host does, from another folder -
        script = joinpath(@__DIR__, "..", "gdelt-mcp", "server.jl");
        project = joinpath(@__DIR__, "..");
        input = """{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}
            {"jsonrpc":"2.0","method":"notifications/initialized"}
            {"jsonrpc":"2.0","id":2,"method":"tools/list"}
            {"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"list_endpoints","arguments":{"contains":"gkg"}}}
            {"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"get_gkg","arguments":{"stamp":"2026"}}}
            """;
        command = Cmd(`$(Base.julia_cmd()) --startup-file=no --project=$(project) $(script)`; dir = tempdir());

        # Pkg.test() runs this file with a load path that holds the test environment only, and a child process
        # inherits it. A host starts the server with the load path of the user, so we take the two settings away -
        command = addenv(command, "JULIA_LOAD_PATH" => nothing, "JULIA_PROJECT" => nothing,
            "GDELT_MCP_DOWNLOADS" => mktempdir());
        output = IOBuffer();
        process = run(pipeline(command; stdin = IOBuffer(input), stdout = output, stderr = devnull));

        # the end of the input ends the server -
        @test process.exitcode == 0

        # one line for each request that has an id, and every line is a JSON-RPC message -
        lines = split(strip(String(take!(output))), "\n");
        @test length(lines) == 4
        answers = [JSON.parse(line) for line ∈ lines];
        @test [answer["id"] for answer ∈ answers] == [1, 2, 3, 4]
        @test answers[1]["result"]["serverInfo"]["name"] == "gdelt"
        @test length(answers[2]["result"]["tools"]) == 16
        @test answers[3]["result"]["isError"] == false
        @test answers[3]["result"]["structuredContent"]["count"] > 0

        # a stamp that is not 14 digits is refused before any request to GDELT -
        @test answers[4]["result"]["isError"] == true
        @test occursin("stamp", answers[4]["result"]["content"][1]["text"]) == true
    end

    @testset "the registration files name the start command of the server" begin
        root = joinpath(@__DIR__, "..");
        start = ["--startup-file=no", "--project=.", "gdelt-mcp/server.jl"];

        # Claude Code reads .mcp.json -
        registration = JSON.parsefile(joinpath(root, ".mcp.json"));
        @test registration["mcpServers"]["gdelt"]["command"] == "julia"
        @test registration["mcpServers"]["gdelt"]["args"] == start

        # Codex reads .codex/config.toml -
        registration = TOML.parsefile(joinpath(root, ".codex", "config.toml"));
        @test registration["mcp_servers"]["gdelt"]["command"] == "julia"
        @test registration["mcp_servers"]["gdelt"]["args"] == start
        @test registration["mcp_servers"]["gdelt"]["startup_timeout_sec"] >= 60

        # Git ignores the downloaded files -
        @test ("gdelt-mcp/downloads/" in readlines(joinpath(root, ".gitignore"))) == true
    end

    # ----------------------------------------------------------------- the fixes of the final review
    @testset "two calls that differ in an argument the SDK applies after the request get their own tables" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            # the SDK reads the whole master file list, and keeps the files of the window: the address of the
            # request is the same for every window -
            early = Dict{String,Any}("endpoint" => "MasterFileList", "arguments" => Dict{String,Any}("stop" => "2015-02-19"));
            late = Dict{String,Any}("endpoint" => "MasterFileList", "arguments" => Dict{String,Any}("start" => "2016-01-01"));
            (failed, first_result) = mcp_call(server, "read_endpoint", early);
            @test failed == false
            (failed, second_result) = mcp_call(server, "read_endpoint", late);
            @test failed == false
            @test first_result["total_rows"] > 0
            @test first_result["rows"] != second_result["rows"]
            for row ∈ second_result["rows"]
                @test row["time"] >= "2016-01-01"
            end

            # the same call again reads the table that the server keeps -
            requests = length(asked);
            (failed, again) = mcp_call(server, "read_endpoint", early);
            @test again["rows"] == first_result["rows"]
            @test length(asked) == requests
        finally
            close(stand_in);
        end
    end

    @testset "a table that was just read is not the next table to go" begin
        configuration = GdeltMCP.server_configuration(test_client(nowhere); downloads = mktempdir());
        for i ∈ 1:8
            GdeltMCP._keep_table!(configuration, "address $(i)", DataFrames.DataFrame(number = [i]));
        end
        @test GdeltMCP._kept_table(configuration, "address 1").number == [1]
        GdeltMCP._keep_table!(configuration, "address 9", DataFrames.DataFrame(number = [9]));
        @test isnothing(GdeltMCP._kept_table(configuration, "address 1")) == false
        @test isnothing(GdeltMCP._kept_table(configuration, "address 2")) == true

        # a table that is read is still dropped 900 seconds after it was made -
        (address, kept_time, table) = configuration["tables"][end];
        @test address == "address 1"
        configuration["tables"][end] = (address, kept_time - 901.0, table);
        @test isnothing(GdeltMCP._kept_table(configuration, "address 1")) == true
    end

    @testset "the next block of a file that was read without a stamp names the stamp" begin
        (stand_in, server, asked) = mcp_gdelt();
        try
            (failed, result) = mcp_call(server, "get_gkg");
            @test failed == false
            @test result["truncated"] == true
            @test result["stamp"] == "20261212144500"
            @test occursin("stamp = \"20261212144500\"", result["advice"]) == true
            @test occursin("first_row = $(result["next_first_row"])", result["advice"]) == true
            @test occursin("GkgFile", result["advice"]) == true
        finally
            close(stand_in);
        end
    end

    @testset "a new file is made only where no file and no link is" begin
        folder = mktempdir();
        outside = joinpath(mktempdir(), "target.csv");

        # a free path: the file is made, and holds what is written to it -
        path = joinpath(folder, "a.csv");
        file = GdeltMCP._open_new_file(path);
        @test isnothing(file) == false
        write(file, "x");
        close(file);
        @test read(path, String) == "x"

        # a path that a file has: nothing is opened, and the file keeps its text -
        @test isnothing(GdeltMCP._open_new_file(path)) == true
        @test read(path, String) == "x"

        # a path that a link has: nothing is opened, and nothing is written where the link points -
        link = joinpath(folder, "b.csv");
        symlink(outside, link);
        @test isnothing(GdeltMCP._open_new_file(link)) == true
        @test ispath(outside) == false
    end

    @testset "download_data returns a short look at a table whose values are lists" begin
        long_list = [Dict{String,Any}("name" => "entity $(i)", "text" => repeat("x", 500)) for i ∈ 1:400];
        rows = [Dict{String,Any}("entities" => long_list, "url" => "https://example.com", "score" => 0.5,
            "empty" => nothing, "tags" => ["a", "b"])];
        short = GdeltMCP._short_rows(rows);
        @test length(JSON.json(short)) < 1000
        @test isa(short[1]["entities"], String) == true
        @test startswith(short[1]["entities"], "[{") == true
        @test endswith(short[1]["entities"], "…") == true
        @test length(short[1]["entities"]) == 201
        @test short[1]["url"] == "https://example.com"
        @test short[1]["score"] == 0.5
        @test isnothing(short[1]["empty"]) == true
        @test short[1]["tags"] == ["a", "b"]
    end

    @testset "one block of a long table does not turn every row of the table into a dictionary" begin
        table = DataFrames.DataFrame(number = collect(1:40000));
        block = GdeltMCP._block(table, "rows", 39990);
        @test block["count"] == 11
        @test block["total_rows"] == 40000
        @test block["rows"][1]["number"] == 39990
        @test block["truncated"] == false
        block = GdeltMCP._block(table, "rows", 301);
        @test [row["number"] for row ∈ block["rows"]] == collect(301:600)
        @test block["next_first_row"] == 601
        @test occursin("rows 301 to 600 of 40000", block["advice"]) == true
        @test_throws ArgumentError GdeltMCP._block(table, "rows", 40001)
        @test GdeltMCP._block(DataFrames.DataFrame(number = Int64[]), "rows", 1)["count"] == 0

        # the named columns only, in a block of a table with two columns -
        wide = DataFrames.DataFrame(a = [1, 2], b = ["x", "y"]);
        @test GdeltMCP._block(wide, "rows", 2; columns = ["b"])["rows"] == [Dict{String,Any}("b" => "y")]

        # the first call compiles the method, and the second call is measured -
        allocated = @allocated GdeltMCP._block(table, "rows", 1);
        @test allocated < 2_000_000
    end
end
