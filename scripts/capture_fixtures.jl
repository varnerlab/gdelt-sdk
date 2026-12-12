# =============================================================================
# GdeltSDK | capture the fixtures of the tests
# =============================================================================
# The tests never call GDELT. They answer each request with a saved GDELT
# response from test/fixtures/. This script makes those saved responses: it
# requests each address in the CAPTURES table below from GDELT, once, and
# writes the response to test/fixtures/<name>.
#
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl doc_artlist.json doc_empty.json
#
# With no argument the script captures every fixture. With arguments it
# captures the fixtures named.
#
# GDELT accepts one request every 5 seconds on the host of its query APIs. On
# 2026-12-12 GDELT answered HTTP 429 to requests that were sent 6.5 seconds
# apart, so this script waits 10 seconds between two requests to that host, and
# 60 seconds after a 429.
#
# The script uses the Downloads standard library and not the package, so that
# the script runs when the package does not load.
#
# A fixture is a real GDELT response. Each request asks for a small result, so
# that the response is saved as GDELT sent it, byte for byte.
# =============================================================================
import Downloads

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));
const _PATH_TO_FIXTURES = joinpath(_PATH_TO_ROOT, "test", "fixtures");

const API_HOST = "https://api.gdeltproject.org";
const DATA_HOST = "https://data.gdeltproject.org";

const API_WAIT_SECONDS = 10.0;        # between two requests to the host of the query APIs
const RATE_LIMIT_WAIT_SECONDS = 60.0; # after an HTTP 429
const MAX_ATTEMPTS = 4;               # tries of one request
const USER_AGENT = "GdeltSDK.jl fixture capture";

# the address of a DOC 2.0 request -
const DOC = API_HOST * "/api/v2/doc/doc";

# the fixtures: the name of the file, and the address to request -
const CAPTURES = [

    # DOC 2.0, the article list -
    (name = "doc_artlist.json", url = DOC * "?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_empty.json", url = DOC * "?query=zzzqqqxxxyyy&mode=artlist&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_error.txt", url = DOC * "?query=a&mode=artlist&format=json"), # GDELT refuses a query of one letter, in plain text
];

"""
    request(address::String) -> Tuple{Int,Vector{UInt8}}

Send an HTTP GET to `address`, and return the HTTP status and the response
body. A status that is not `200` is returned, not thrown, so that the caller
decides what a `429` means.
"""
function request(address::String)::Tuple{Int,Vector{UInt8}}

    buffer = IOBuffer();
    response = Downloads.request(address; output = buffer, throw = false,
        headers = ["User-Agent" => USER_AGENT], timeout = 120);

    # no response came back -
    if (isa(response, Downloads.RequestError) == true)
        error("no response from $(address): $(response.message)");
    end

    return (Int(response.status), take!(buffer));
end

"""
    capture(name::String, address::String) -> String

Request `address` from GDELT and write the response body to
`test/fixtures/<name>`. A request that GDELT answers with HTTP `429` is sent
again after `RATE_LIMIT_WAIT_SECONDS`.

### Returns
- `String`: the path of the file that was written.
"""
function capture(name::String, address::String)::String

    is_api_request = startswith(address, API_HOST);

    status = 0;
    body = UInt8[];
    for attempt ∈ 1:MAX_ATTEMPTS

        status, body = request(address);

        # pace the requests to the host of the query APIs -
        if (is_api_request == true)
            sleep(API_WAIT_SECONDS);
        end

        # anything but a 429 is the answer -
        if (status != 429)
            break;
        end
        println("  429 from GDELT, waiting $(RATE_LIMIT_WAIT_SECONDS) seconds (attempt $(attempt) of $(MAX_ATTEMPTS))");
        sleep(RATE_LIMIT_WAIT_SECONDS);
    end

    if (status != 200)
        error("GDELT answered HTTP $(status) for $(name): $(first(String(copy(body)), 200))");
    end

    # write the response as GDELT sent it -
    mkpath(_PATH_TO_FIXTURES);
    path = joinpath(_PATH_TO_FIXTURES, name);
    write(path, body);

    return path;
end

"""
    main(arguments::Vector{String}) -> Nothing

Capture the fixtures named in `arguments`, or every fixture of the `CAPTURES`
table when `arguments` is empty, and print one line for each.
"""
function main(arguments::Vector{String})::Nothing

    # an argument that is not the name of a fixture is a mistake -
    names = [row.name for row ∈ CAPTURES];
    for argument ∈ arguments
        if (in(argument, names) == false)
            error("$(argument) is not a fixture. The fixtures are: $(join(names, ", "))");
        end
    end

    for row ∈ CAPTURES

        # skip a fixture that was not asked for -
        if (isempty(arguments) == false && in(row.name, arguments) == false)
            continue;
        end

        path = capture(row.name, row.url);
        println("$(row.name): $(filesize(path)) bytes");
    end

    return nothing;
end

main(ARGS);
