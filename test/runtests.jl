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
using Logging

# the local servers of the tests announce every start and every stop. Show
# warnings and errors only, so that a failed test is easy to find in the output -
global_logger(ConsoleLogger(stderr, Logging.Warn));

include("server.jl"); # the local server of the tests, and the fixtures

@testset "GdeltSDK" begin
    include("docs.jl");        # README and documentation
    include("recorder.jl"); # the recorder
    include("client.jl");   # the client and the error
    include("query_contracts.jl"); # published parameters and fixture capture
    include("query.jl");       # the query APIs
    include("response_regressions.jl");
    include("utility.jl");     # the functions that turn the bytes of a GDELT file into a table
    include("files.jl");       # the file feeds: GDELT 2.0 and GDELT 1.0
    include("datasets.jl");    # the other datasets, and the lookup tables
    include("operations.jl");  # every endpoint model, checked by reflection
    include("mcp.jl");         # the GDELT MCP server, the code in gdelt-mcp/
end
