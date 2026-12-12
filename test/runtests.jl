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
    include("query.jl");       # the query APIs
    include("utility.jl");     # the functions that turn the bytes of a GDELT file into a table
    include("files.jl");       # the file feeds: GDELT 2.0 and GDELT 1.0
    include("datasets.jl");    # the other datasets, and the lookup tables
end
