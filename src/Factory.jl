# =============================================================================
# GdeltSDK | the factory
# =============================================================================
# The constructor of the client that checks its values, and the helpers that
# every build(...) method shares. The build(...) and url(...) methods of the
# endpoint models are in src/factory/, one file for each kind of GDELT source.
# =============================================================================
# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #
"""
    GdeltClient(; api_base_url::String = GDELT_API_BASE_URL, data_base_url::String = GDELT_DATA_BASE_URL,
        user_agent::String = "GdeltSDK.jl", timeout_seconds::Float64 = 120.0,
        min_interval_seconds::Float64 = 5.0, retry_wait_seconds::Vector{Float64} = [15.0, 30.0, 60.0]) -> GdeltClient

Build a [`GdeltClient`](@ref), and check every value. The call `GdeltClient()`
returns a client for the two GDELT hosts with the default settings.

### Arguments
- `api_base_url::String`: the host of the query APIs.
- `data_base_url::String`: the host of the files.
- `user_agent::String`: the value of the `User-Agent` header of each request.
- `timeout_seconds::Float64`: how long a request waits for GDELT to send data. Greater than `0`.
- `min_interval_seconds::Float64`: the shortest time between two requests to the host of the query APIs. At least `5.0` when `api_base_url` is [`GDELT_API_BASE_URL`](@ref), because GDELT answers HTTP `429` to faster requests. Any other host, e.g. a server on your machine, takes any interval from `0.0`.
- `retry_wait_seconds::Vector{Float64}`: how long to wait before each retry. No entry is negative.

### Returns
- `GdeltClient`: the client, ready to pass to [`url`](@ref), [`api`](@ref), and [`download`](@ref).

### Throws
- `ArgumentError`: when a host or the user agent is blank, when `timeout_seconds` is not greater than `0`, when `min_interval_seconds` is negative or is below `5.0` for the GDELT host, or when `retry_wait_seconds` holds a negative entry.

### Example
```julia
client = GdeltClient();
patient_client = GdeltClient(min_interval_seconds = 10.0);
```
"""
function GdeltClient(; api_base_url::String = GDELT_API_BASE_URL,
    data_base_url::String = GDELT_DATA_BASE_URL, user_agent::String = "GdeltSDK.jl",
    timeout_seconds::Float64 = 120.0, min_interval_seconds::Float64 = 5.0,
    retry_wait_seconds::Vector{Float64} = [15.0, 30.0, 60.0])::GdeltClient

    # the text values: none is blank -
    if (isempty(strip(api_base_url)) == true)
        throw(ArgumentError("GdeltClient: api_base_url is blank"));
    end
    if (isempty(strip(data_base_url)) == true)
        throw(ArgumentError("GdeltClient: data_base_url is blank"));
    end
    if (isempty(strip(user_agent)) == true)
        throw(ArgumentError("GdeltClient: user_agent is blank"));
    end

    # the timeout: a request has to be given some time -
    if ((timeout_seconds > 0.0) == false)
        throw(ArgumentError("GdeltClient: timeout_seconds must be greater than 0, got $(timeout_seconds)"));
    end

    # the pacing: never negative, and at least 5 seconds on the GDELT host -
    if ((min_interval_seconds >= 0.0) == false)
        throw(ArgumentError("GdeltClient: min_interval_seconds must not be negative, got $(min_interval_seconds)"));
    end
    is_gdelt_host = (rstrip(api_base_url, '/') == GDELT_API_BASE_URL);
    if (is_gdelt_host == true && min_interval_seconds < 5.0)
        throw(ArgumentError("GdeltClient: min_interval_seconds must be at least 5.0 for " *
            "$(GDELT_API_BASE_URL), got $(min_interval_seconds). GDELT answers HTTP 429 to " *
            "requests that are sent faster."));
    end

    # the waits before the retries: none is negative -
    for wait_seconds ∈ retry_wait_seconds
        if ((wait_seconds >= 0.0) == false)
            throw(ArgumentError("GdeltClient: retry_wait_seconds must not hold a negative entry, got $(wait_seconds)"));
        end
    end

    # the hosts are stored without a trailing slash, so that url(...) can add a path -
    return GdeltClient(String(rstrip(api_base_url, '/')), String(rstrip(data_base_url, '/')),
        user_agent, timeout_seconds, min_interval_seconds, copy(retry_wait_seconds));
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
