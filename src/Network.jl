# =============================================================================
# GdeltSDK | the network
# =============================================================================
# The one HTTP call of the package, and the api(...) and download(...) methods
# that are built on the call.
#
# GDELT accepts one request every 5 seconds on the host of its query APIs, and
# answers HTTP 429 to a client that sends requests faster. So every request to
# that host waits its turn: the package keeps the time of the last request to
# each host, and a request sleeps until min_interval_seconds of the client have
# passed since that time. The clock is kept in this module and not in the
# client, so two clients in one Julia session share the clock. Two Julia
# processes on one machine do not share the clock; the retry of a 429 covers a
# collision between two processes.
#
# Requests to the host of the files are not paced.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the time of the last request to each paced host, in seconds on the monotonic clock -
const _LAST_REQUEST_TIME = Dict{String,Float64}();

# one request at a time reads and sets the time of the last request -
const _PACE_LOCK = ReentrantLock();

# how much of a response body, or of a transport error, a GdeltError keeps -
const _MESSAGE_LENGTH = 300;

"""
    _host_key(address::String) -> String

The pacing key for an address. Case, a final DNS dot, and an explicit default
port do not distinguish hosts. All addresses of GDELT's query host share one
clock, including redirects from a different host.
"""
function _host_key(address::String)::String

    uri = HTTP.URI(address);
    host = rstrip(lowercase(uri.host), '.');
    if (host == "api.gdeltproject.org")
        return host;
    end

    port = uri.port;
    if (isempty(port) == true)
        if (lowercase(uri.scheme) == "https")
            port = "443";
        elseif (lowercase(uri.scheme) == "http")
            port = "80";
        end
    end

    return "$(host):$(port)";
end

"""
    _pace!(client::GdeltClient, request_url::String) -> Nothing

Space requests to the configured query host by `client.min_interval_seconds`.
Every request to GDELT’s public query host observes at least five seconds,
including a redirect from another host. File hosts use no pacing interval.

A task that waits holds the lock, so that two tasks in one Julia session send
their requests one interval apart and not at the same moment.
"""
function _pace!(client::GdeltClient, request_url::String)::Nothing

    # only the host of the query APIs is paced -
    host = _host_key(request_url);
    interval = client.min_interval_seconds;
    if (host == _host_key(GDELT_API_BASE_URL))
        interval = max(5.0, interval);
    elseif (host != _host_key(client.api_base_url))
        return nothing;
    end

    lock(_PACE_LOCK);
    try

        # sleep for what is left of the interval -
        last_request_time = get(_LAST_REQUEST_TIME, host, -Inf);
        wait_seconds = last_request_time + interval - time_ns() / 1.0e9;
        if (wait_seconds > 0.0)
            sleep(wait_seconds);
        end

        # this request is now the last request to the host -
        _LAST_REQUEST_TIME[host] = time_ns() / 1.0e9;
    finally
        unlock(_PACE_LOCK);
    end

    return nothing;
end

"""
    _root_cause(exception) -> Any

The error at the bottom of an error of the HTTP library. The HTTP library wraps
the error that stopped a request in its own error types, each of which holds
the wrapped error in a field named `error`.
"""
function _root_cause(exception)

    cause = exception;
    while (hasproperty(cause, :error) == true)
        cause = getproperty(cause, :error);
    end

    return cause;
end

"""
    _send(client::GdeltClient, request_url::String, request_headers, path) -> HTTP.Response

Send the GET and follow up to three redirects. Each hop passes through the
pacing clock. A streamed hop opens its output file afresh so only the final
body reaches the caller.
"""
function _send(client::GdeltClient, request_url::String, request_headers::Vector{Pair{String,String}},
    path::Union{Nothing,String})::HTTP.Response

    timeout = ceil(Int, client.timeout_seconds);
    address = request_url;
    for hop ∈ 0:3
        _pace!(client, address);
        sink = nothing;
        if (isnothing(path) == false)
            sink = open(path, "w");
        end
        response = try
            HTTP.get(address, request_headers; status_exception = false, retry = false, redirect = false,
                connect_timeout = timeout, readtimeout = timeout, response_stream = sink);
        finally
            if (isnothing(sink) == false)
                close(sink);
            end
        end

        location = HTTP.header(response, "Location");
        if (HTTP.isredirect(response) == false || isempty(location) == true || hop == 3)
            return response;
        end
        address = string(HTTP.resolvereference(HTTP.URI(address), location));
    end

    throw(GdeltError(nothing, request_url, "redirect limit exceeded"));
end

"""
    _body_start(response::HTTP.Response, path::Union{Nothing,String}) -> String

The first `_MESSAGE_LENGTH` characters of a response body, for the message of
a `GdeltError`. The body is in the file at `path` when [`_send`](@ref) was
given a `path`, and in `response` otherwise.
"""
function _body_start(response::HTTP.Response, path::Union{Nothing,String})::String

    bytes = UInt8[];
    if (isnothing(path) == true)
        bytes = copy(response.body);
    elseif (isfile(path) == true)
        file = open(path, "r");
        bytes = read(file, 4 * _MESSAGE_LENGTH);
        close(file);
    end

    return first(_valid_text(bytes), _MESSAGE_LENGTH);
end

"""
    _http_get(client::GdeltClient, request_url::String, path::Union{Nothing,String} = nothing) -> Vector{UInt8}

Send an HTTP GET to `request_url`, and return the response body. The call
paces a request to the host of the query APIs, follows a redirect, and retries
a request that failed in a way that a later try can fix.

A request is retried when GDELT answers HTTP `429` (too many requests), when
GDELT answers an HTTP status of `500` or above, and when no response comes
back. The wait before each retry is the next entry of
`client.retry_wait_seconds`. Any other status, e.g. `404`, is not retried.

### Arguments
- `client::GdeltClient`: the client, which holds the user agent, the timeout, the pacing interval, and the waits before the retries.
- `request_url::String`: the complete address of the request.
- `path::Union{Nothing,String}`: a file to write the response body to. The default, `nothing`, keeps the body in memory.

### Returns
- `Vector{UInt8}`: the response body, for a complete HTTP `200` response. With a `path` the body is in the file, and the function returns no bytes.

### Throws
- `GdeltError`: when the last try fails. The `status` field holds the HTTP status, or `nothing` when no response came back.
- `InterruptException`: when the user stops the call.
"""
function _http_get(client::GdeltClient, request_url::String,
    path::Union{Nothing,String} = nothing)::Vector{UInt8}

    request_headers = ["User-Agent" => client.user_agent];
    number_of_retries = length(client.retry_wait_seconds);

    for attempt ∈ 1:(number_of_retries + 1)

        # send the request -
        response = nothing;
        failure = nothing;
        try
            response = _send(client, request_url, request_headers, path);
        catch exception

            # an interrupt is the user stopping the call, not a network failure -
            cause = _root_cause(exception);
            if (isa(cause, InterruptException) == true)
                throw(cause);
            end

            # open, close, and other local errors cannot be fixed by sending another GET -
            if (isa(exception, Union{HTTP.ConnectError,HTTP.RequestError,HTTP.TimeoutError}) == false)
                rethrow();
            end
            if (isa(exception, HTTP.RequestError) == true && isa(cause, SystemError) == true)
                throw(cause);
            end

            # no response came back, so the error has no status -
            failure = GdeltError(nothing, request_url,
                first(sprint(showerror, cause), _MESSAGE_LENGTH));
        end

        if (isnothing(response) == false)

            # the client requests a complete representation on every GET -
            if (response.status == 200 && isempty(HTTP.header(response, "Content-Range")) == true)
                if (isnothing(path) == true)
                    return response.body;
                end
                return UInt8[];
            end

            if (200 <= response.status < 300)
                throw(GdeltError(Int(response.status), request_url, "the GET did not return a complete response"));
            end

            # GDELT answered with an error. Only a 429 and a server error are worth another try -
            failure = GdeltError(Int(response.status), request_url, _body_start(response, path));
            if (response.status != 429 && response.status < 500)
                throw(failure);
            end
        end

        # out of retries: raise the failure of the last try -
        if (attempt > number_of_retries)
            throw(failure);
        end

        # wait, and try again -
        wait_seconds = client.retry_wait_seconds[attempt];
        @warn "The request failed, retrying in $(wait_seconds) seconds (retry $(attempt) of $(number_of_retries))" error = sprint(showerror, failure);
        sleep(wait_seconds);
    end

    # the loop always returns or throws -
    throw(GdeltError(nothing, request_url, "the request was never sent"));
end

"""
    _is_binary(model::Type) -> Bool

Whether the response of an endpoint is a packed file, and not text. The
[`api`](@ref) method hands the body of a packed file to the handler as bytes,
`Vector{UInt8}`, and the body of any other endpoint as a `String`.
"""
function _is_binary(model::Type)::Bool

    return (model <: AbstractGdeltFileEndpointModel);
end

"""
    _is_windowed_list(model::Type) -> Bool

Whether an endpoint is a file list that is too long to hold in memory, so that
the [`api`](@ref) method reads the list from a temporary file and keeps the
lines between the `start` and the `stop` of the model. Such a model has the
fields `start` and `stop`.
"""
function _is_windowed_list(model::Type)::Bool

    return in(model, [MyGdeltMasterFileListEndpointModel, MyGdeltWebNGramsFileListEndpointModel,
        MyGdeltEntityGraphFileListEndpointModel]);
end

"""
    _is_joined_list(model::Type) -> Bool

Whether an endpoint is a GDELT 1.0 file list, which GDELT keeps as two lists:
the MD5 hashes of the files, and their sizes. The [`api`](@ref) method requests
both lists and joins them on the name of the file.
"""
function _is_joined_list(model::Type)::Bool

    return (model === MyGdeltV1EventsFileListEndpointModel || model === MyGdeltV1GkgFileListEndpointModel);
end

"""
    _joined_list_body(client::GdeltClient, request_url::String) -> String

The file list of a GDELT 1.0 folder, as one text with a line
`<size> <md5> <url>` per file. The `request_url` is the address of the list of
MD5 hashes, which ends with `md5sums`. The list of sizes is in the same folder,
under the name `filesizes`.
"""
function _joined_list_body(client::GdeltClient, request_url::String)::String

    # the folder of the two lists, with its last slash -
    folder_url = request_url[1:(end - length("md5sums"))];

    md5_text = _valid_text(_http_get(client, request_url));
    hashes = _v1_inventory(md5_text, request_url; checksums = true);
    size_url = folder_url * "filesizes";
    size_text = _valid_text(_http_get(client, size_url));
    sizes = _v1_inventory(size_text, size_url; checksums = false);

    return _joined_list_text(hashes, sizes, folder_url);
end

"""
    _assert_fits_in_memory(model::AbstractGdeltEndpointModel) -> Nothing

Refuse the GDELT 1.0 events archive of all years and monthly Geographic Graph
archives before a request can load the compressed file into memory.

### Throws
- `ArgumentError`: when `model` selects either oversized archive. The message gives the call to save the archive.
"""
function _assert_fits_in_memory(model::AbstractGdeltEndpointModel)::Nothing

    if (isa(model, MyGdeltV1EventsFileEndpointModel) == true && model.name == _GDELT_V1_MASTER_NAME)
        throw(ArgumentError("the file $(_GDELT_V1_MASTER_NAME).zip is 1.1 GB, which does not fit " *
            "a table in memory. Save the file with download(client, model, directory)."));
    end

    if (isa(model, MyGdeltGeographicGraphFileEndpointModel) == true && length(model.date) == 6)
        throw(ArgumentError("monthly Geographic Graph archives are typically 15–20 GB compressed. " *
            "Save the file with download(client, model, directory)."));
    end

    return nothing;
end

"""
    _windowed_list(client::GdeltClient, model, handler)

Download the inventory to a temporary file. The default file-list handler
parses one line at a time into the result table. A custom handler receives
the matching lines as one string.
"""
function _windowed_list(client::GdeltClient, model::AbstractGdeltFileListEndpointModel, handler::Function)

    directory = mktempdir();
    try
        path = download(client, model, directory);
        file = open(path, "r");
        try
            if (handler === _default_handler || handler === process_file_list_response_dataframe)
                return _file_list_table(eachline(file), model.start, model.stop);
            end

            # custom handlers take the selected lines as text, without a trailing newline -
            buffer = IOBuffer();
            for raw_line ∈ eachline(file)
                line = _valid_text(Vector{UInt8}(raw_line));
                if (isnothing(model.start) == false || isnothing(model.stop) == false)
                    entry = _file_list_entry(line);
                    if (isnothing(entry) == true || _in_file_window(entry.time, model.start, model.stop) == false)
                        continue;
                    end
                end
                if (position(buffer) > 0)
                    write(buffer, '\n');
                end
                write(buffer, line);
            end
            return handler(typeof(model), String(take!(buffer)));
        finally
            close(file);
        end
    finally
        rm(directory; recursive = true, force = true);
    end
end

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    api(client::GdeltClient, model::AbstractGdeltEndpointModel; handler::Function = _default_handler)

Call the GDELT endpoint that `model` describes, and return the result of the
handler, which is a `DataFrame` for the default handler of every endpoint.

The method builds the address with [`url`](@ref), sends an HTTP GET, and hands
the response body to `handler`. A request to the host of the query APIs waits
its turn, so that GDELT gets at most one request every
`client.min_interval_seconds`, and a request that GDELT answers with HTTP `429`
is sent again after a wait.

### Arguments
- `client::GdeltClient`: the client, which holds the hosts and the request settings.
- `model::AbstractGdeltEndpointModel`: the endpoint model, from a [`build`](@ref) method.
- `handler::Function`: called as `handler(typeof(model), body)`, where `body` is the response body: a `String`, or the bytes `Vector{UInt8}` for a model of a packed file, e.g. a GDELT 2.0 events file. The default is the handler of the endpoint, which returns a `DataFrame`.

### Returns
- The value that `handler` returns: a `DataFrame` with one row per record, for the default handler.

### Throws
- `ArgumentError`: when a field of `model` holds a value that the `build` method of the model refuses, or when the archive is the GDELT 1.0 events file of all years or a monthly Geographic Graph file. Save those archives with the `download` method.
- `GdeltError`: when the request fails, or when GDELT answers HTTP `200` with an error message in place of a result.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
articles = api(client, model);
```
"""
function api(client::GdeltClient, model::AbstractGdeltEndpointModel;
    handler::Function = _default_handler)

    # the address of the request, which also checks the model -
    request_url = url(client, model);

    # check the archive size before sending the request -
    _assert_fits_in_memory(model);

    # a handler error carries the address of the request that supplied its body -
    try
        if (_is_windowed_list(typeof(model)) == true)
            return _windowed_list(client, model, handler);
        end

        body = nothing;
        if (_is_binary(typeof(model)) == true)
            body = _http_get(client, request_url);
        elseif (_is_joined_list(typeof(model)) == true)
            body = _joined_list_body(client, request_url);
        else
            body = _valid_text(_http_get(client, request_url));
        end

        return handler(typeof(model), body);
    catch exception
        if (isa(exception, GdeltError) == true && isempty(exception.url) == true)
            throw(GdeltError(exception.status, request_url, exception.message));
        end
        rethrow();
    end
end

"""
    download(client::GdeltClient, model::Union{AbstractGdeltFileEndpointModel,AbstractGdeltFileListEndpointModel},
        directory::AbstractString) -> String

Save the GDELT file, or the file list, that `model` describes into `directory`,
as GDELT sent it, and return the path of the saved file. The file keeps the
name that it has on GDELT's server, e.g. `20261212141500.gkg.csv.zip`.

Each download streams the response into its own temporary file in `directory`.
A complete HTTP `200` response replaces the destination in a single rename.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the files and the request settings.
- `model`: the endpoint model of a file or of a file list, from a [`build`](@ref) method.
- `directory::AbstractString`: the folder to save the file in. The folder is made when it does not exist.

### Returns
- `String`: the path of the saved file. A file of the same name in `directory` is replaced.

### Throws
- `ArgumentError`: when a field of `model` holds a value that the `build` method of the model refuses.
- `GdeltError`: when the request fails, e.g. with the status `404` for a stamp that GDELT has no file for.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltGkgFileEndpointModel, (stamp = "20261212141500",));
path = download(client, model, "data");
```
"""
function Base.download(client::GdeltClient,
    model::Union{AbstractGdeltFileEndpointModel,AbstractGdeltFileListEndpointModel},
    directory::AbstractString)::String

    # the address of the request, which also checks the model -
    request_url = url(client, model);

    # the file keeps its name -
    mkpath(directory);
    path = joinpath(directory, _file_name(request_url));
    part_path, file = mktemp(directory; cleanup = false);

    # only this transfer owns the temporary path -
    try
        close(file);
        _http_get(client, request_url, part_path);
        Base.Filesystem.rename(part_path, path);
    finally
        rm(part_path; force = true);
    end

    return path;
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
