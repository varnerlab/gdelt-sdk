# =============================================================================
# GdeltSDK | tests of the client and the error
# =============================================================================
using GdeltSDK
import HTTP

@testset "the client" begin

    # the defaults -
    client = GdeltClient();
    @test client.api_base_url == "https://api.gdeltproject.org"
    @test client.data_base_url == "https://data.gdeltproject.org"
    @test client.min_interval_seconds == 5.0
    @test client.retry_wait_seconds == [15.0, 30.0, 60.0]

    # the real API host has a floor of 5 seconds between requests -
    @test_throws ArgumentError GdeltClient(min_interval_seconds = 4.9)
    @test_throws ArgumentError GdeltClient(api_base_url = "https://api.gdeltproject.org/", min_interval_seconds = 0.0)

    # any other host takes any interval -
    local_client = GdeltClient(api_base_url = "http://127.0.0.1:8080", min_interval_seconds = 0.0);
    @test local_client.min_interval_seconds == 0.0

    # values that no host takes -
    @test_throws ArgumentError GdeltClient(timeout_seconds = 0.0)
    @test_throws ArgumentError GdeltClient(retry_wait_seconds = [-1.0])

    # the error says whether GDELT answered -
    @test sprint(showerror, GdeltError(404, "https://x/y", "Not Found")) == "GdeltError: HTTP 404 from https://x/y: Not Found"
    @test sprint(showerror, GdeltError(nothing, "https://x/y", "connection refused")) == "GdeltError: no response from https://x/y: connection refused"

    # an answer with no text, e.g. the HTTP 404 of the data host, ends at the address -
    @test sprint(showerror, GdeltError(404, "https://x/y", "")) == "GdeltError: HTTP 404 from https://x/y"
    @test sprint(showerror, GdeltError(nothing, "https://x/y", "")) == "GdeltError: no response from https://x/y"

    # the abstract hierarchy -
    @test AbstractGdeltDocEndpointModel <: AbstractGdeltQueryEndpointModel
    @test AbstractGdeltQueryEndpointModel <: AbstractGdeltEndpointModel
    @test AbstractGdeltEventsFileEndpointModel <: AbstractGdeltFileEndpointModel
    @test AbstractGdeltLookupEndpointModel <: AbstractGdeltEndpointModel
end

@testset "a 200 returns the body" begin

    seen = HTTP.Request[];
    server, base_url = start_server() do request
        push!(seen, request);
        return HTTP.Response(200, "hello");
    end
    try
        body = GdeltSDK._http_get(test_client(base_url), base_url * "/x");
        @test body == Vector{UInt8}("hello")
        @test HTTP.header(seen[1], "User-Agent") == "GdeltSDK.jl"
    finally
        close(server);
    end
end

@testset "a 429 is retried" begin

    calls = Ref(0);
    server, base_url = start_server() do request
        calls[] += 1;
        if (calls[] <= 2)
            return HTTP.Response(429, "Please limit requests to one every 5 seconds");
        end
        return HTTP.Response(200, "ok");
    end
    try
        body = quietly(() -> GdeltSDK._http_get(test_client(base_url), base_url * "/x"));
        @test body == Vector{UInt8}("ok")
        @test calls[] == 3
    finally
        close(server);
    end
end

@testset "a 500 is retried, then raised" begin

    calls = Ref(0);
    server, base_url = start_server() do request
        calls[] += 1;
        return HTTP.Response(503, "Service Unavailable");
    end
    try
        failure = try
            quietly(() -> GdeltSDK._http_get(test_client(base_url), base_url * "/x"));
        catch exception
            exception
        end
        @test failure isa GdeltError
        @test failure.status == 503
        @test failure.url == base_url * "/x"
        @test failure.message == "Service Unavailable"
        @test calls[] == 4 # one try and three retries
    finally
        close(server);
    end
end

@testset "a 404 is raised at once" begin

    calls = Ref(0);
    server, base_url = start_server() do request
        calls[] += 1;
        return HTTP.Response(404, repeat("x", 500));
    end
    try
        failure = try
            GdeltSDK._http_get(test_client(base_url), base_url * "/x");
        catch exception
            exception
        end
        @test failure isa GdeltError
        @test failure.status == 404
        @test length(failure.message) == 300 # the start of the body only
        @test calls[] == 1
    finally
        close(server);
    end
end

@testset "a transport failure has no status" begin

    # nothing listens on this port, so the connection is refused -
    base_url = "http://127.0.0.1:$(free_port())";
    client = GdeltClient(api_base_url = base_url, data_base_url = base_url,
        min_interval_seconds = 0.0, retry_wait_seconds = [0.1, 0.1, 0.1]);

    started = time();
    failure = try
        quietly(() -> GdeltSDK._http_get(client, base_url * "/x"));
    catch exception
        exception
    end
    @test failure isa GdeltError
    @test failure.status === nothing
    @test failure.url == base_url * "/x"
    @test time() - started >= 0.3 # three retries, 0.1 seconds apart

    # an interrupt inside the HTTP library is the user stopping the call, not a transport failure -
    wrapped = HTTP.RequestError(HTTP.Request("GET", "/"), InterruptException());
    @test GdeltSDK._root_cause(wrapped) isa InterruptException
end

@testset "a redirect is followed" begin

    server, base_url = start_server() do request
        if (request.target == "/old")
            return HTTP.Response(301, ["Location" => "/new"]);
        end
        return HTTP.Response(200, "moved here");
    end
    try
        @test GdeltSDK._http_get(test_client(base_url), base_url * "/old") == Vector{UInt8}("moved here")
    finally
        close(server);
    end
end

@testset "requests to the API host are paced" begin

    server, base_url = start_server() do request
        return HTTP.Response(200, "ok");
    end
    try
        client = GdeltClient(api_base_url = base_url, data_base_url = "http://127.0.0.1:1",
            min_interval_seconds = 0.3);
        started = time();
        for _ ∈ 1:3
            GdeltSDK._http_get(client, base_url * "/x");
        end
        @test time() - started >= 0.6

        # a second client of the same host shares the clock of the first -
        other_client = GdeltClient(api_base_url = base_url, data_base_url = "http://127.0.0.1:1",
            min_interval_seconds = 0.3);
        started = time();
        GdeltSDK._http_get(client, base_url * "/x");
        GdeltSDK._http_get(other_client, base_url * "/x");
        @test time() - started >= 0.3
    finally
        close(server);
    end
end

@testset "requests to the data host are not paced" begin

    server, base_url = start_server() do request
        return HTTP.Response(200, "ok");
    end
    try
        client = GdeltClient(api_base_url = "http://127.0.0.1:1", data_base_url = base_url,
            min_interval_seconds = 5.0);
        started = time();
        for _ ∈ 1:3
            GdeltSDK._http_get(client, base_url * "/x");
        end
        @test time() - started < 2.0
    finally
        close(server);
    end
end
