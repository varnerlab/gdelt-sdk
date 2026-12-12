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

# the time of the last request to each paced host, in seconds since the epoch, keyed by "host:port" -
const _LAST_REQUEST_TIME = Dict{String,Float64}();

# one request at a time reads and sets the time of the last request -
const _PACE_LOCK = ReentrantLock();

# how much of a response body, or of a transport error, a GdeltError keeps -
const _MESSAGE_LENGTH = 300;

"""
    _host_key(address::String) -> String

The host and the port of an address, as `"host:port"`, e.g.
`"api.gdeltproject.org:"` for `https://api.gdeltproject.org/api/v2/doc/doc`.
The pacing clock is kept for each such key.
"""
function _host_key(address::String)::String

    uri = HTTP.URI(address);

    return "$(uri.host):$(uri.port)";
end

"""
    _pace!(client::GdeltClient, request_url::String) -> Nothing

Wait until `client.min_interval_seconds` have passed since the last request to
the host of the query APIs, and record the time of this request. The function
returns at once when `request_url` is on any other host, e.g. the host of the
files.

A task that waits holds the lock, so that two tasks in one Julia session send
their requests one interval apart and not at the same moment.
"""
function _pace!(client::GdeltClient, request_url::String)::Nothing

    # only the host of the query APIs is paced -
    host = _host_key(request_url);
    if (host != _host_key(client.api_base_url))
        return nothing;
    end

    lock(_PACE_LOCK);
    try

        # sleep for what is left of the interval -
        last_request_time = get(_LAST_REQUEST_TIME, host, 0.0);
        wait_seconds = last_request_time + client.min_interval_seconds - time();
        if (wait_seconds > 0.0)
            sleep(wait_seconds);
        end

        # this request is now the last request to the host -
        _LAST_REQUEST_TIME[host] = time();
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
    _send(request_url::String, request_headers::Vector{Pair{String,String}},
        timeout_seconds::Int, path::Union{Nothing,String}) -> HTTP.Response

Send one HTTP GET to `request_url`, and return the response. The HTTP library
does not throw for a status and does not retry, because [`_http_get`](@ref)
handles the status and the retries.

With a `path`, the HTTP library writes the response body to the file at `path`
as the body arrives, so that a large GDELT file is never held in memory. The
file is replaced by each call.
"""
function _send(request_url::String, request_headers::Vector{Pair{String,String}},
    timeout_seconds::Int, path::Union{Nothing,String})::HTTP.Response

    # the body in memory -
    if (isnothing(path) == true)
        return HTTP.get(request_url, request_headers; status_exception = false,
            retry = false, redirect = true, readtimeout = timeout_seconds);
    end

    # the body in a file -
    sink = open(path, "w");
    try
        return HTTP.get(request_url, request_headers; status_exception = false,
            retry = false, redirect = true, readtimeout = timeout_seconds, response_stream = sink);
    finally
        close(sink);
    end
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
- `Vector{UInt8}`: the response body, when the status is from `200` to `299`. With a `path` the body is in the file, and the function returns no bytes.

### Throws
- `GdeltError`: when the last try fails. The `status` field holds the HTTP status, or `nothing` when no response came back.
- `InterruptException`: when the user stops the call.
"""
function _http_get(client::GdeltClient, request_url::String,
    path::Union{Nothing,String} = nothing)::Vector{UInt8}

    request_headers = ["User-Agent" => client.user_agent];
    timeout_seconds = ceil(Int, client.timeout_seconds);
    number_of_retries = length(client.retry_wait_seconds);

    for attempt ∈ 1:(number_of_retries + 1)

        # wait for our turn on the host of the query APIs -
        _pace!(client, request_url);

        # send the request -
        response = nothing;
        failure = nothing;
        try
            response = _send(request_url, request_headers, timeout_seconds, path);
        catch exception

            # an interrupt is the user stopping the call, not a network failure -
            cause = _root_cause(exception);
            if (isa(cause, InterruptException) == true)
                throw(cause);
            end

            # no response came back, so the error has no status -
            failure = GdeltError(nothing, request_url,
                first(sprint(showerror, cause), _MESSAGE_LENGTH));
        end

        if (isnothing(response) == false)

            # a status from 200 to 299 is a successful call -
            if (200 <= response.status < 300)
                if (isnothing(path) == true)
                    return response.body;
                end
                return UInt8[];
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

    md5_text = String(_http_get(client, request_url));
    size_text = String(_http_get(client, folder_url * "filesizes"));

    return _joined_list_text(md5_text, size_text, folder_url);
end

"""
    _assert_fits_in_memory(model::AbstractGdeltEndpointModel) -> Nothing

Refuse the one GDELT file that is too large for a table in memory: the GDELT
1.0 events file of all years, which is 1.1 GB.

### Throws
- `ArgumentError`: when `model` describes that file. The message says to use the `download` method.
"""
function _assert_fits_in_memory(model::AbstractGdeltEndpointModel)::Nothing

    if (isa(model, MyGdeltV1EventsFileEndpointModel) == true && model.name == _GDELT_V1_MASTER_NAME)
        throw(ArgumentError("the file $(_GDELT_V1_MASTER_NAME).zip is 1.1 GB, which does not fit " *
            "a table in memory. Save the file with download(client, model, directory)."));
    end

    return nothing;
end

"""
    _line_in_window(line::AbstractString, start::Union{Nothing,DateTime}, stop::Union{Nothing,DateTime}) -> Bool

Whether a line of a file list names a file whose time is `start` or later and
`stop` or earlier. An end that is `nothing` is open. With both ends open every
line is in the window.
"""
function _line_in_window(line::AbstractString, start::Union{Nothing,DateTime},
    stop::Union{Nothing,DateTime})::Bool

    if (isnothing(start) == true && isnothing(stop) == true)
        return true;
    end

    # a line that names no file is in no window -
    entry = _file_list_entry(line);
    if (isnothing(entry) == true)
        return false;
    end

    if (isnothing(start) == false && entry.time < start)
        return false;
    end

    if (isnothing(stop) == false && entry.time > stop)
        return false;
    end

    return true;
end

"""
    _windowed_list_body(client::GdeltClient, model::AbstractGdeltFileListEndpointModel) -> String

The lines of a long file list that are in the window of `model`, joined into
one text. The list is saved to a temporary file and read line by line, so that
a list of 130 MB never becomes a text of 130 MB in memory. The temporary file
is deleted before the function returns.
"""
function _windowed_list_body(client::GdeltClient, model::AbstractGdeltFileListEndpointModel)::String

    directory = mktempdir();
    try
        path = download(client, model, directory);

        lines = String[];
        for line ∈ eachline(path)
            if (_line_in_window(line, model.start, model.stop) == true)
                push!(lines, line);
            end
        end

        return join(lines, "\n");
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
- `ArgumentError`: when a field of `model` holds a value that the `build` method of the model refuses, and for the GDELT 1.0 events file of all years, which is 1.1 GB: save that file with the `download` method.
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

    # one file is too large for a table -
    _assert_fits_in_memory(model);

    # make the request. The body of a packed file stays bytes, the body of a
    # long file list is cut to the window of the model, the two lists of a
    # GDELT 1.0 folder are joined into one, and any other body is text -
    body = nothing;
    if (_is_binary(typeof(model)) == true)
        body = _http_get(client, request_url);
    elseif (_is_windowed_list(typeof(model)) == true)
        body = _windowed_list_body(client, model);
    elseif (_is_joined_list(typeof(model)) == true)
        body = _joined_list_body(client, request_url);
    else
        body = String(_http_get(client, request_url));
    end

    # process the response. A handler that finds an error message in the body
    # does not know the address, so the address is filled in here -
    try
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

Use the `download` method to keep a file, and for a file that is too large for
a table in memory. The body is written to disk as it arrives. The file is
written under a name that ends with `.part` and renamed when the download is
complete, so that a download that fails leaves no file that looks complete.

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
    part_path = path * ".part";

    # write to the .part name, and rename when the body is complete -
    try
        _http_get(client, request_url, part_path);
        mv(part_path, path; force = true);
    finally
        rm(part_path; force = true);
    end

    return path;
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
