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
    _http_get(client::GdeltClient, request_url::String) -> Vector{UInt8}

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

### Returns
- `Vector{UInt8}`: the response body, when the status is from `200` to `299`.

### Throws
- `GdeltError`: when the last try fails. The `status` field holds the HTTP status, or `nothing` when no response came back.
- `InterruptException`: when the user stops the call.
"""
function _http_get(client::GdeltClient, request_url::String)::Vector{UInt8}

    request_headers = ["User-Agent" => client.user_agent];
    timeout_seconds = ceil(Int, client.timeout_seconds);
    number_of_retries = length(client.retry_wait_seconds);

    for attempt ∈ 1:(number_of_retries + 1)

        # wait for our turn on the host of the query APIs -
        _pace!(client, request_url);

        # send the request. We handle the status and the retries on our own, so
        # the HTTP library does NOT throw for a status and does NOT retry -
        response = nothing;
        failure = nothing;
        try
            response = HTTP.get(request_url, request_headers; status_exception = false,
                retry = false, redirect = true, readtimeout = timeout_seconds);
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
                return response.body;
            end

            # GDELT answered with an error. Only a 429 and a server error are worth another try -
            failure = GdeltError(Int(response.status), request_url,
                first(String(copy(response.body)), _MESSAGE_LENGTH));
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
- `handler::Function`: called as `handler(typeof(model), body)`, where `body` is the response body as a `String`. The default is the handler of the endpoint, which returns a `DataFrame`.

### Returns
- The value that `handler` returns: a `DataFrame` with one row per record, for the default handler.

### Throws
- `ArgumentError`: when a field of `model` holds a value that the `build` method of the model refuses.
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

    # make the request -
    body = String(_http_get(client, request_url));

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

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
