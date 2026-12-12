# =============================================================================
# GdeltSDK | the local server of the tests, and the fixtures
# =============================================================================
# No test calls GDELT. A test starts an HTTP server on this machine with
# start_server(...), points a client at the server with test_client(...), and
# answers each request with a saved GDELT response, which fixture(...) reads
# from test/fixtures/.
# =============================================================================
import HTTP
import Logging
import ZipArchives

"""
    fixture(name::String) -> Vector{UInt8}

Read the saved GDELT response `test/fixtures/<name>`, as bytes.
"""
function fixture(name::String)::Vector{UInt8}

    return read(joinpath(@__DIR__, "fixtures", name));
end

"""
    free_port() -> Int

A port on this machine that nothing is listening on.
"""
function free_port()::Int

    port, probe = HTTP.Sockets.listenany(HTTP.Sockets.localhost, 18800);
    close(probe);

    return Int(port);
end

"""
    start_server(respond::Function) -> Tuple{HTTP.Server,String}

Start an HTTP server on a free port of this machine. The server answers each
request with `respond(request::HTTP.Request)`, which returns an `HTTP.Response`.

### Returns
- `Tuple{HTTP.Server,String}`: the server, which the caller closes with `close(server)`, and the base URL of the server, e.g. `"http://127.0.0.1:18801"`.
"""
function start_server(respond::Function)::Tuple{HTTP.Server,String}

    port = free_port();
    server = HTTP.serve!(respond, "127.0.0.1", port; verbose = false);

    return (server, "http://127.0.0.1:$(port)");
end

"""
    test_client(base_url::String) -> GdeltClient

A client whose two hosts are both `base_url`, which does not pace its requests,
and which does not wait before a retry.
"""
function test_client(base_url::String)::GdeltClient

    return GdeltClient(api_base_url = base_url, data_base_url = base_url,
        min_interval_seconds = 0.0, retry_wait_seconds = [0.0, 0.0, 0.0]);
end

"""
    quietly(action::Function) -> Any

Run `action()` with the log messages turned off, and return its result. The
tests of a retry use this function, so that the warning of each retry is not
printed.
"""
function quietly(action::Function)

    return Logging.with_logger(action, Logging.NullLogger());
end

"""
    zip_of(entries::Vector{Pair{String,String}}) -> Vector{UInt8}

The bytes of a zip file that holds `entries`, each a name and its text.
"""
function zip_of(entries::Vector{Pair{String,String}})::Vector{UInt8}

    buffer = IOBuffer();
    writer = ZipArchives.ZipWriter(buffer);
    for (name, text) ∈ entries
        ZipArchives.zip_newfile(writer, name; compress = true);
        write(writer, text);
    end
    close(writer);

    return take!(buffer);
end
