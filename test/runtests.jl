# =============================================================================
# GdeltSDK | the tests
# =============================================================================
# Every test runs offline. The package tests call a server on this machine that
# serves saved GDELT responses from test/fixtures/. Run the tests from the
# repository folder:
#
#   julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'
# =============================================================================
using Test

include("server.jl"); # the local server of the tests, and the fixtures

@testset "GdeltSDK" begin
    include("recorder.jl"); # the recorder, which this package does not hold yet
    include("client.jl");   # the client and the error
    include("query.jl");    # the query APIs: DOC 2.0
end
