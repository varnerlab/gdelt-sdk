# =============================================================================
# GdeltSDK | tests of the client and the error
# =============================================================================
using GdeltSDK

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

    # the abstract hierarchy -
    @test AbstractGdeltDocEndpointModel <: AbstractGdeltQueryEndpointModel
    @test AbstractGdeltQueryEndpointModel <: AbstractGdeltEndpointModel
    @test AbstractGdeltEventsFileEndpointModel <: AbstractGdeltFileEndpointModel
    @test AbstractGdeltLookupEndpointModel <: AbstractGdeltEndpointModel
end
