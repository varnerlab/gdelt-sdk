# =============================================================================
# GdeltSDK | the factory
# =============================================================================
# Every model is made with a build(...) method:
#
#     model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
#
# The build method makes an empty model, fills in its fields from the
# NamedTuple, and checks every value. The checks of a model are in its
# _assert_endpoint method. Each model also has a url(...) method, which returns
# the complete address of the request: the host of the client, the path, and
# the query string. The url method runs the checks of the model again, because
# a field of a model can be changed after the model was built.
#
# This file holds what every model shares: the helpers that read the data of a
# build(...) call, the checks on one value, the query string, and the
# constructor of the client. The build(...) and url(...) methods of the models
# are in src/factory/, one file for each kind of GDELT source.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# === READING THE DATA OF A build(...) CALL BELOW HERE ======================= #
"""
    _assert_keys(data::NamedTuple, model::Type, name::String) -> NamedTuple

Return `data` when every key of `data` is a field of `model`.

A `NamedTuple` takes any key. Without this check a misspelled key, such as
`timspan` for `timespan`, would be dropped, and the request would go out
without the filter that the caller asked for.

### Throws
- `ArgumentError`: when `data` holds a key that is not a field of `model`. The message lists the keys that `model` takes.
"""
function _assert_keys(data::NamedTuple, model::Type, name::String)::NamedTuple

    known = fieldnames(model);
    for key ∈ keys(data)

        if (in(key, known) == true)
            continue;
        end

        # say what the model does take, so the typo is easy to see -
        takes = "It takes no keys.";
        if (isempty(known) == false)
            takes = "It takes: " * join(known, ", ") * ".";
        end
        throw(ArgumentError("$(name) does not have the key $(key). $(takes)"));
    end

    return data;
end

"""
    _typed_value(value, kind::Type, key::Symbol, name::String)

Return `value` as a `kind`, where `kind` is the type of the field that `value`
is for: `String`, `Int64`, `Bool`, or `DateTime`.

Any text is taken for a `String` field, and any whole number for an `Int64`
field. A `Bool` is not taken for a number: `true` for a `maxrecords` is a
mistake, and Julia would otherwise read it as `1`.

### Throws
- `ArgumentError`: when `value` is not of the kind that the field takes. The message names the key, the value, and the kind.
"""
function _typed_value(value, kind::Type, key::Symbol, name::String)

    if (kind === String && isa(value, AbstractString) == true)
        return String(value);
    end

    if (kind === Bool && isa(value, Bool) == true)
        return value;
    end

    if (kind === Int64 && isa(value, Integer) == true && isa(value, Bool) == false)
        return Int64(value);
    end

    if (kind === DateTime && isa(value, DateTime) == true)
        return value;
    end

    # the plain word for each kind, for the message -
    word = "text, a String";
    if (kind === Bool)
        word = "true or false";
    elseif (kind === Int64)
        word = "a whole number, an Int64";
    elseif (kind === DateTime)
        word = "a DateTime, e.g. DateTime(2026, 12, 1)";
    end

    throw(ArgumentError("$(name) got $(key) = $(repr(value)), of type $(typeof(value)). " *
        "The $(key) key takes $(word)."));
end

"""
    _required_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

Return the value that `data` holds under the required key `key`, as a `kind`.

### Throws
- `ArgumentError`: when `data` does not have `key`, when the value is `nothing`, or when the value is not of the kind that the field takes.
"""
function _required_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

    if (haskey(data, key) == false || isnothing(data[key]) == true)
        throw(ArgumentError("$(name) needs the $(key) key: it is required, and the data does " *
            "not have it. Add $(key) = ... to the NamedTuple that you pass to build(...)."));
    end

    return _typed_value(data[key], kind, key, name);
end

"""
    _optional_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

Return the value that `data` holds under the optional key `key`, as a `kind`, or
`nothing` when `data` does not have the key. A key whose value is `nothing`
reads the same as a key that was left out.

### Throws
- `ArgumentError`: when the value is not of the kind that the field takes.
"""
function _optional_value(data::NamedTuple, key::Symbol, kind::Type, name::String)

    if (haskey(data, key) == false || isnothing(data[key]) == true)
        return nothing;
    end

    return _typed_value(data[key], kind, key, name);
end

"""
    _default_value(data::NamedTuple, key::Symbol, kind::Type, default, name::String)

Return the value that `data` holds under the optional key `key`, as a `kind`, or
`default` when `data` does not have the key. A key whose value is `nothing`
reads the same as a key that was left out.

### Throws
- `ArgumentError`: when the value is not of the kind that the field takes.
"""
function _default_value(data::NamedTuple, key::Symbol, kind::Type, default, name::String)

    value = _optional_value(data, key, kind, name);
    if (isnothing(value) == true)
        return default;
    end

    return value;
end

# === READING THE DATA OF A build(...) CALL ABOVE HERE ======================= #

# === THE CHECKS ON ONE VALUE BELOW HERE ===================================== #
# Each check takes the value, the name of its field, and the name of its model,
# and throws an ArgumentError that names all three. A check on an optional
# field returns at once when the value is nothing, because a field that was
# left out has nothing to check.

"""
    _assert_built(model, name::String)

Return `model` when every field of `model` was set, which is what the `build`
method of its type does.

A model made with the empty constructor, e.g. `MyGdeltDocArticleListEndpointModel()`,
has fields that were never set. Julia can tell this for a field that holds
text, and those are the fields this function checks. A number that was never
set holds whatever was in memory, so the checks on the value of each number are
the only guard for a number.

### Throws
- `ArgumentError`: when a field of `model` was never set.
"""
function _assert_built(model, name::String)

    for field ∈ fieldnames(typeof(model))
        if (isdefined(model, field) == false)
            throw(ArgumentError("this $(name) was never built: its $(field) field is not set. " *
                "Make the model with build($(name), data), not with $(name)()."));
        end
    end

    return model;
end

"""
    _assert_text(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it holds text that is not blank.

### Throws
- `ArgumentError`: when `value` is empty, or holds only spaces.
"""
function _assert_text(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (isempty(strip(value)) == true)
        throw(ArgumentError("$(name) got a blank $(field). Give $(field) some text."));
    end

    return value;
end

"""
    _assert_one_of(value::Union{Nothing,String}, allowed::Vector{String}, field::String, name::String)

Return `value` when it is one of `allowed`. GDELT ignores a value that is not
in its list for some fields, so we catch the typo here, where we can name the
field and list what the field takes.

### Throws
- `ArgumentError`: when `value` is not in `allowed`.
"""
function _assert_one_of(value::Union{Nothing,String}, allowed::Vector{String}, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (in(value, allowed) == false)

        # write each allowed value the way it is typed in Julia -
        listed = Array{String,1}();
        for item ∈ allowed
            push!(listed, repr(item));
        end
        throw(ArgumentError("$(name) got $(field) = $(repr(value)), which is not one of " *
            join(listed, ", ") * "."));
    end

    return value;
end

"""
    _assert_between(value::Union{Nothing,Int64}, low::Int64, high::Int64, field::String, name::String)

Return `value` when it lies between `low` and `high`, both included.

### Throws
- `ArgumentError`: when `value` is less than `low` or greater than `high`.
"""
function _assert_between(value::Union{Nothing,Int64}, low::Int64, high::Int64, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (value < low || value > high)
        throw(ArgumentError("$(name) got $(field) = $(value). GDELT takes a $(field) " *
            "between $(low) and $(high)."));
    end

    return value;
end

"""
    _assert_at_least(value::Union{Nothing,Int64}, low::Int64, field::String, name::String)

Return `value` when it is `low` or more.

### Throws
- `ArgumentError`: when `value` is less than `low`.
"""
function _assert_at_least(value::Union{Nothing,Int64}, low::Int64, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (value < low)
        throw(ArgumentError("$(name) got $(field) = $(value). GDELT takes a $(field) of $(low) or more."));
    end

    return value;
end

"""
    _assert_listed(value::Union{Nothing,String}, allowed::Vector{String}, field::String, name::String)

Return `value` when it is a list of entries of `allowed`, separated by commas
with no spaces, e.g. `"name,url"`.

### Throws
- `ArgumentError`: when an entry of `value` is not in `allowed`. A blank `value` has one blank entry, which is not in `allowed`.
"""
function _assert_listed(value::Union{Nothing,String}, allowed::Vector{String}, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    for entry ∈ split(value, ',')
        if (in(entry, allowed) == false)
            throw(ArgumentError("$(name) got $(field) = $(repr(value)), whose entry $(repr(String(entry))) " *
                "is not one of " * join(allowed, ", ") * ". Separate the entries with commas, e.g. \"name,url\"."));
        end
    end

    return value;
end

"""
    _assert_timespan(value::Union{Nothing,String}, units::Vector{String}, field::String, name::String)

Return `value` when it is a GDELT timespan: a whole number followed by one of
`units`, with no space, e.g. `"15min"`, `"24h"`, or `"3months"`. Each query API
takes its own units. The count must be positive and a minute window must span
at least 15 minutes. Uppercase and lowercase units have the same meaning.

### Throws
- `ArgumentError`: when the count, unit, or duration is invalid.
"""
function _assert_timespan(value::Union{Nothing,String}, units::Vector{String}, field::String,
    name::String)

    if (isnothing(value) == true)
        return value;
    end

    # split the value into its digits and its unit -
    found = match(r"^([0-9]+)([a-z]+)\z", lowercase(value));
    if (isnothing(found) == true || in(found.captures[2], units) == false)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is a whole number " *
            "followed by one of " * join(units, ", ") * ", e.g. \"1d\"."));
    end

    count = tryparse(Int, found.captures[1]);
    if (isnothing(count) == true || count < 1)
        throw(ArgumentError("$(name) needs a positive whole number in $(field)."));
    end
    if (found.captures[2] == "min" && count < 15)
        throw(ArgumentError("$(name) needs a timespan of at least 15 minutes."));
    end

    return value;
end

"""
    _stamp_datetime(value::String) -> Union{Nothing,DateTime}

The time that a GDELT time stamp names, or `nothing` when `value` is not a time
stamp. A GDELT time stamp is 14 digits, `yyyymmddHHMMSS`, in UTC, e.g.
`"20261212124500"`.
"""
function _stamp_datetime(value::String)::Union{Nothing,DateTime}

    # 14 digits, and nothing else -
    if (isnothing(match(r"^[0-9]{14}$", value)) == true)
        return nothing;
    end

    # the digits have to name a real time: month 13 is 14 digits too -
    return tryparse(DateTime, value, dateformat"yyyymmddHHMMSS");
end

"""
    _assert_stamp(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is a GDELT time stamp: 14 digits, `yyyymmddHHMMSS`, that
name a real time in UTC.

### Throws
- `ArgumentError`: when `value` is not 14 digits, or when the digits do not name a real time.
"""
function _assert_stamp(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (isnothing(_stamp_datetime(value)) == true)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is 14 digits, " *
            "yyyymmddHHMMSS, that name a real time in UTC, e.g. \"20261212124500\"."));
    end

    return value;
end

"""
    _assert_day(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is a day: 8 digits, `yyyymmdd`, that name a real day.

### Throws
- `ArgumentError`: when `value` is not 8 digits, or when the digits do not name a real day.
"""
function _assert_day(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    # 8 digits, which also have to name a real day: 20261232 is 8 digits too -
    is_day = (isnothing(match(r"^[0-9]{8}$", value)) == false);
    if (is_day == false || isnothing(tryparse(Date, value, dateformat"yyyymmdd")) == true)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is 8 digits, " *
            "yyyymmdd, that name a real day, e.g. \"20261211\"."));
    end

    return value;
end

"""
    _assert_day_or_month(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is a day, 8 digits `yyyymmdd` that name a real day, or a
month, 6 digits `yyyymm` that name a real month.

### Throws
- `ArgumentError`: when `value` is neither a day nor a month.
"""
function _assert_day_or_month(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    # 8 digits of a real day, or 6 digits of a real month -
    is_day = (isnothing(match(r"^[0-9]{8}$", value)) == false &&
        isnothing(tryparse(Date, value, dateformat"yyyymmdd")) == false);
    is_month = (isnothing(match(r"^[0-9]{6}$", value)) == false &&
        isnothing(tryparse(Date, value, dateformat"yyyymm")) == false);
    if (is_day == false && is_month == false)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is a day as 8 digits " *
            "yyyymmdd, e.g. \"20261201\", or a month as 6 digits yyyymm, e.g. \"201704\"."));
    end

    return value;
end

"""
    _assert_station(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is the identifier of a television station: letters and
digits, e.g. `"CNN"`. The identifier becomes part of the name of a file, so no
other character is let through.

### Throws
- `ArgumentError`: when `value` is empty, or holds a character that is not a letter or a digit.
"""
function _assert_station(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (isnothing(match(r"^[A-Za-z0-9]+$", value)) == true)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is the identifier of " *
            "a station: letters and digits, e.g. \"CNN\"."));
    end

    return value;
end

"""
    _assert_show(value::Union{Nothing,String}, field::String, name::String)

Return `value` when it is the identifier of a show in the Internet Archive,
e.g. `"BBC_World_Service_20200601_000000"`. An identifier of the Internet
Archive is made of letters, digits, and the characters `_`, `-`, and `.`. The
identifier becomes part of the name of a file, so no other character is let
through.

### Throws
- `ArgumentError`: when `value` is empty, or holds another character.
"""
function _assert_show(value::Union{Nothing,String}, field::String, name::String)

    if (isnothing(value) == true)
        return value;
    end

    if (isnothing(match(r"^[A-Za-z0-9_.-]+$", value)) == true)
        throw(ArgumentError("$(name) got $(field) = $(repr(value)). A $(field) is the identifier of " *
            "a show in the Internet Archive: letters, digits, and the characters _ - and ., " *
            "e.g. \"BBC_World_Service_20200601_000000\"."));
    end

    return value;
end

"""
    _assert_window(timespan::Union{Nothing,String}, startdatetime::Union{Nothing,String},
        enddatetime::Union{Nothing,String}, name::String)

Check the search window of a query. A query names its window in one of two
ways: a `timespan` that counts back from now, or a `startdatetime` and an
`enddatetime`, either of which can be left out. The function returns `nothing`.

### Throws
- `ArgumentError`: when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.
"""
function _assert_window(timespan::Union{Nothing,String}, startdatetime::Union{Nothing,String},
    enddatetime::Union{Nothing,String}, name::String)::Nothing

    # a timespan and a start or an end are two different windows -
    has_dates = (isnothing(startdatetime) == false || isnothing(enddatetime) == false);
    if (isnothing(timespan) == false && has_dates == true)
        throw(ArgumentError("$(name) got a timespan together with a startdatetime or an " *
            "enddatetime. Give the timespan, or give the two dates, not both."));
    end

    # the window ends after it starts. Time stamps of the same length sort as text -
    if (isnothing(startdatetime) == false && isnothing(enddatetime) == false && enddatetime < startdatetime)
        throw(ArgumentError("$(name) got an enddatetime, $(enddatetime), that is before its " *
            "startdatetime, $(startdatetime)."));
    end

    return nothing;
end

"""
    _assert_time_window(start::Union{Nothing,DateTime}, stop::Union{Nothing,DateTime}, name::String)

Check the window of a file list: the `stop` is not before the `start`. Either
end can be left out. The function returns `nothing`.

### Throws
- `ArgumentError`: when `stop` is before `start`.
"""
function _assert_time_window(start::Union{Nothing,DateTime}, stop::Union{Nothing,DateTime},
    name::String)::Nothing

    if (isnothing(start) == false && isnothing(stop) == false && stop < start)
        throw(ArgumentError("$(name) got a stop, $(stop), that is before its start, $(start)."));
    end

    return nothing;
end

# === THE CHECKS ON ONE VALUE ABOVE HERE ===================================== #

# === THE QUERY STRING BELOW HERE ============================================ #
"""
    _add_option!(options::Vector{Pair{String,String}}, key::String,
        value::Union{Nothing,String,Int64}) -> Vector{Pair{String,String}}

Add `key => value` to the options of a query string, as text. A `value` of
`nothing` adds no option, which is how a field that was left out of a model is
left out of the request.
"""
function _add_option!(options::Vector{Pair{String,String}}, key::String,
    value::Union{Nothing,String,Int64})::Vector{Pair{String,String}}

    if (isnothing(value) == true)
        return options;
    end

    push!(options, key => string(value));
    return options;
end

"""
    _query_string(options::Vector{Pair{String,String}}) -> String

The query string of a URL: `""` for no options, and otherwise `?` followed by
`key=value` for each option, joined by `&`, in the order given. Each value is
percent-encoded, so a query that holds a space, a quote, or a colon reaches
GDELT as the caller wrote it.
"""
function _query_string(options::Vector{Pair{String,String}})::String

    if (isempty(options) == true)
        return "";
    end

    pieces = String[];
    for (key, value) ∈ options
        push!(pieces, key * "=" * HTTP.escapeuri(value));
    end

    return "?" * join(pieces, "&");
end

# === THE QUERY STRING ABOVE HERE ============================================ #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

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
- `timeout_seconds::Float64`: the connection and read timeouts in seconds. HTTP.jl uses whole seconds, so the client rounds a positive fraction up.
- `min_interval_seconds::Float64`: the shortest time between two requests to the host of the query APIs. At least `5.0` for the host in [`GDELT_API_BASE_URL`](@ref), including addresses that spell out port `443`, because GDELT answers HTTP `429` to faster requests. Any other host, e.g. a server on your machine, takes any interval from `0.0`.
- `retry_wait_seconds::Vector{Float64}`: how long to wait before each retry. No entry is negative.

### Returns
- `GdeltClient`: the client, ready to pass to [`url`](@ref), [`api`](@ref), and [`download`](@ref).

### Throws
- `ArgumentError`: when a host or the user agent is blank, when `timeout_seconds` cannot represent a positive HTTP timeout, when `min_interval_seconds` is negative or is below `5.0` for the GDELT host, or when `retry_wait_seconds` holds a negative entry.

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
    if ((0.0 < timeout_seconds < Float64(typemax(Int))) == false)
        throw(ArgumentError("GdeltClient: timeout_seconds must round to a positive finite Int, got $(timeout_seconds)"));
    end

    # the pacing: never negative, and at least 5 seconds on the GDELT host -
    if ((min_interval_seconds >= 0.0) == false)
        throw(ArgumentError("GdeltClient: min_interval_seconds must not be negative, got $(min_interval_seconds)"));
    end
    is_gdelt_host = (_host_key(api_base_url) == _host_key(GDELT_API_BASE_URL));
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
        user_agent, ceil(timeout_seconds), min_interval_seconds, copy(retry_wait_seconds));
end

"""
    build(model::Type{T}) where T <: AbstractGdeltEndpointModel -> T

Build an endpoint model that needs no data, e.g. a lookup table. The call
`build(model)` is the same as `build(model, NamedTuple())`.

### Throws
- `ArgumentError`: when the model has a required key.
"""
function build(model::Type{T})::T where T <: AbstractGdeltEndpointModel

    return build(model, NamedTuple());
end

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
