# =============================================================================
# GdeltSDK | a pretend GDELT for the tests of the recorder
# =============================================================================
# The recorder reads two things from GDELT's data host: the list of the newest
# files, gdeltv2/lastupdate.txt, and the GKG zip of a batch. The FakeGdelt type
# of this file answers both on the local server, and a test sets the fields of
# a FakeGdelt to say what GDELT has and how GDELT fails.
#
# The run_fake function runs a recorder against a FakeGdelt for a number of
# cycles, with no real waiting.
# =============================================================================
import HTTP

# the filter file of the recorder tests, and the version that the recorder derives from the file -
const FILTER_TEXT = "keywords = [\"nfl\"]\n";
const FILTER_VERSION = bytes2hex(sha256(FILTER_TEXT))[1:12];

# five batches, 15 minutes apart -
const S = ["20261101000000", "20261101001500", "20261101003000", "20261101004500", "20261101010000"];

"""
    batch_file(stamp::String) -> String

The file name of the GKG zip of the batch `stamp`.
"""
function batch_file(stamp::String)::String
    return stamp * ".gkg.csv.zip";
end

"""
    meta_file(dir::String, stamp::String) -> String

The path of the description that the recorder writes for the batch `stamp`,
under the data folder `dir`, for the filters of `FILTER_TEXT`.
"""
function meta_file(dir::String, stamp::String)::String
    return joinpath(dir, "matches", FILTER_VERSION, stamp * ".meta.toml");
end

"""
    good_zip() -> Vector{UInt8}

A GKG zip with two rows, one of which matches the filters of `FILTER_TEXT`.
"""
function good_zip()::Vector{UInt8}
    return zip_of(gkg_row(url = "nfl-game") * "\n" * gkg_row(url = "weather") * "\n");
end

"""
    read_beat(dir::String) -> Dict{String,Any}

The heartbeat of the recorder of the data folder `dir`.
"""
function read_beat(dir::String)::Dict{String,Any}
    return TOML.parsefile(joinpath(dir, "state", "heartbeat.toml"));
end

"""
    log_of(dir::String) -> String

The log of the recorder of the data folder `dir`.
"""
function log_of(dir::String)::String
    return read(joinpath(dir, "logs", "recorder.log"), String);
end

"""
    no_hook(name::String) -> Nothing

The hook of a `FakeGdelt` that does nothing.
"""
function no_hook(name::String)::Nothing
    return nothing;
end

"""
    mutable struct FakeGdelt

A pretend GDELT data host.

### Fields
- `zips::Dict{String,Vector{UInt8}}`: the GKG zips that GDELT has, by file name. A request for any other zip is answered with HTTP `404`.
- `newest::String`: the file name that the list of the newest files gives. The list holds the size and the MD5 hash of `zips[newest]`.
- `down::Bool`: `true` closes the connection of every request with no answer, as an internet outage does.
- `wrong_hash::Bool`: `true` writes a wrong MD5 hash in the list.
- `status::Dict{String,Int}`: an HTTP status to answer with, by file name, in place of the file. The list has the name `"lastupdate.txt"`.
- `drop::Set{String}`: the file names whose connection is closed with no answer.
- `delay::Dict{String,Float64}`: the seconds to wait before answering, by file name.
- `hook::Function`: called with the file name of each request, after the delay and before the answer.
- `asked::Vector{String}`: the file name of every request, in order.
"""
mutable struct FakeGdelt
    zips::Dict{String,Vector{UInt8}}
    newest::String
    down::Bool
    wrong_hash::Bool
    status::Dict{String,Int}
    drop::Set{String}
    delay::Dict{String,Float64}
    hook::Function
    asked::Vector{String}
end

"""
    FakeGdelt(stamps::Vector{String}, newest::String) -> FakeGdelt

A pretend GDELT that has a good zip for each batch of `stamps`, and lists the
batch `newest` as the newest batch.
"""
function FakeGdelt(stamps::Vector{String}, newest::String)::FakeGdelt

    zips = Dict{String,Vector{UInt8}}();
    for stamp ∈ stamps
        zips[batch_file(stamp)] = good_zip();
    end

    return FakeGdelt(zips, batch_file(newest), false, false, Dict{String,Int}(), Set{String}(),
        Dict{String,Float64}(), no_hook, String[]);
end

"""
    answer(fake::FakeGdelt, name::String) -> HTTP.Response

The answer of the pretend GDELT to a request for the file `name`.
"""
function answer(fake::FakeGdelt, name::String)::HTTP.Response

    if (haskey(fake.status, name) == true)
        return HTTP.Response(fake.status[name], "the pretend GDELT answers $(fake.status[name])");
    end

    # the list of the newest files: an events file, then the GKG file. GDELT
    # writes each address with http:// and its own host -
    if (name == "lastupdate.txt")
        zip = fake.zips[fake.newest];
        hash = bytes2hex(md5(zip));
        if (fake.wrong_hash == true)
            hash = repeat("0", 32);
        end
        stamp = fake.newest[1:14];
        return HTTP.Response(200, "1 abc http://data.gdeltproject.org/gdeltv2/$(stamp).export.CSV.zip\n" *
            "$(length(zip)) $(hash) http://data.gdeltproject.org/gdeltv2/$(fake.newest)\n");
    end

    if (haskey(fake.zips, name) == false)
        return HTTP.Response(404, "not found");
    end

    return HTTP.Response(200, fake.zips[name]);
end

"""
    (fake::FakeGdelt)(stream::HTTP.Stream) -> Nothing

Handle one request to the pretend GDELT: note the file name, close the
connection with no answer when the test asks for an outage, wait, call the
hook, and answer.
"""
function (fake::FakeGdelt)(stream::HTTP.Stream)::Nothing

    name = String(basename(stream.message.target));
    push!(fake.asked, name);

    # a slow answer, and what the test wants to do while the request is open -
    if (haskey(fake.delay, name) == true)
        sleep(fake.delay[name]);
    end
    fake.hook(name);

    # an outage: the connection ends, and no answer comes back -
    if (fake.down == true || in(name, fake.drop) == true)
        close(stream.stream);
        return nothing;
    end

    response = answer(fake, name);
    HTTP.setstatus(stream, response.status);
    HTTP.startwrite(stream);
    write(stream, response.body);

    return nothing;
end

"""
    asked_for(fake::FakeGdelt, name::String) -> Int

How many times the pretend GDELT was asked for the file `name`.
"""
function asked_for(fake::FakeGdelt, name::String)::Int
    return count(==(name), fake.asked);
end

"""
    mutable struct FakeClock <: Function

A clock that a test sets. Calling the clock returns its time.

### Fields
- `now::DateTime`: the time, in UTC.
"""
mutable struct FakeClock <: Function
    now::DateTime
end

"""
    (clock::FakeClock)() -> DateTime

The time of the clock.
"""
function (clock::FakeClock)()::DateTime
    return clock.now;
end

"""
    mutable struct FakeDisk <: Function

A disk whose free space a test sets. Calling the disk with a path returns the
free space.

### Fields
- `free::Float64`: the free space, in bytes.
"""
mutable struct FakeDisk <: Function
    free::Float64
end

"""
    (disk::FakeDisk)(path::AbstractString) -> Float64

The free space of the disk, in bytes.
"""
function (disk::FakeDisk)(path::AbstractString)::Float64
    return disk.free;
end

"""
    mutable struct FakePause <: Function

The function that a test gives a recorder in place of `sleep`. The pause does
not wait. The pause notes the seconds of each wait and the heartbeat at that
moment, calls the hook of the test, and stops the recorder after `limit` waits.

### Fields
- `recorder::Union{Nothing,GdeltRecorder}`: the recorder to stop.
- `dir::String`: the data folder of the recorder.
- `limit::Int`: the number of waits after which the pause stops the recorder.
- `on_pause::Function`: called with the number of the wait, at the end of each wait.
- `waits::Vector{Float64}`: the seconds of each wait.
- `beats::Vector{Dict{String,Any}}`: the heartbeat at each wait.
"""
mutable struct FakePause <: Function
    recorder::Union{Nothing,GdeltRecorder}
    dir::String
    limit::Int
    on_pause::Function
    waits::Vector{Float64}
    beats::Vector{Dict{String,Any}}
end

"""
    (pause::FakePause)(seconds::Real) -> Nothing

One wait of the recorder under test.
"""
function (pause::FakePause)(seconds::Real)::Nothing

    push!(pause.waits, Float64(seconds));
    push!(pause.beats, read_beat(pause.dir));
    pause.on_pause(length(pause.waits));

    if (length(pause.waits) >= pause.limit)
        stop!(pause.recorder);
    end

    return nothing;
end

"""
    no_pause_hook(number::Int) -> Nothing

The hook of a `FakePause` that does nothing.
"""
function no_pause_hook(number::Int)::Nothing
    return nothing;
end

"""
    fake_root(dir::String; catchup::Int = 672) -> String

A new root folder with a `config/` folder for a recorder under test: the
filters of `FILTER_TEXT`, and settings that save to the data folder `dir`,
poll every 10 seconds, warn under 10 GB free, and stop under 2 GB free.
"""
function fake_root(dir::String; catchup::Int = 672)::String

    root = mktempdir();
    mkpath(joinpath(root, "config"));
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT);
    write(joinpath(root, "config", "settings.toml"), "data_dir = $(repr(dir))\npoll_seconds = 10\n" *
        "max_catchup_batches = $(catchup)\nwarn_free_gb = 10\nstop_free_gb = 2\n");

    return root;
end

"""
    fake_recorder(dir::String, base_url::String; catchup::Int = 672) -> GdeltRecorder

A recorder for the data folder `dir` that reads the pretend GDELT at
`base_url`. The recorder does not retry a request, has 100 GB of free disk, a
clock that stands at 2026-11-01 01:05 UTC, and makes one wait per cycle.
"""
function fake_recorder(dir::String, base_url::String; catchup::Int = 672)::GdeltRecorder

    client = GdeltClient(api_base_url = base_url, data_base_url = base_url,
        min_interval_seconds = 0.0, retry_wait_seconds = Float64[]);
    recorder = connect_recorder(fake_root(dir; catchup = catchup); client = client);
    recorder.clock = FakeClock(DateTime(2026, 11, 1, 1, 5));
    recorder.free_space = FakeDisk(100e9);
    recorder.wait_step_seconds = 86400.0;

    return recorder;
end

"""
    fake_server(fake::FakeGdelt) -> Tuple{HTTP.Server,String}

Start the pretend GDELT `fake` on a free port of this machine.

### Returns
- `Tuple{HTTP.Server,String}`: the server, which the caller closes with `close(server)`, and the base URL of the server.
"""
function fake_server(fake::FakeGdelt)::Tuple{HTTP.Server,String}

    port = free_port();
    server = HTTP.listen!(fake, "127.0.0.1", port; verbose = false);

    return (server, "http://127.0.0.1:$(port)");
end

"""
    run_fake(dir::String, fake::FakeGdelt; pauses::Int = 1, catchup::Int = 672,
        on_pause::Function = no_pause_hook, prepare::Function = identity,
        duration_seconds::Union{Nothing,Real} = nothing) -> NamedTuple

Run a recorder on the data folder `dir` against the pretend GDELT `fake`, until
the recorder has waited `pauses` times. A cycle ends with one wait: 10 seconds
after a cycle that worked, and 30 seconds or more after a cycle that failed.

### Arguments
- `on_pause::Function`: called with the number of the wait, at the end of each wait.
- `prepare::Function`: called with the recorder before the run, e.g. to set its disk or its clock.
- `duration_seconds::Union{Nothing,Real}`: passed to `record!`.

### Returns
- `NamedTuple`: with the fields `recorder`, `waits` (the seconds of each wait), and `beats` (the heartbeat at each wait).
"""
function run_fake(dir::String, fake::FakeGdelt; pauses::Int = 1, catchup::Int = 672,
    on_pause::Function = no_pause_hook, prepare::Function = identity,
    duration_seconds::Union{Nothing,Real} = nothing)::NamedTuple

    server, base_url = fake_server(fake);
    try
        recorder = fake_recorder(dir, base_url; catchup = catchup);
        pause = FakePause(recorder, dir, pauses, on_pause, Float64[], Dict{String,Any}[]);
        recorder.pause = pause;
        prepare(recorder);

        # the recorder prints every line of its log. The tests read the log file -
        redirect_stdout(devnull) do
            record!(recorder; duration_seconds = duration_seconds);
        end
        return (recorder = recorder, waits = pause.waits, beats = pause.beats);
    finally
        close(server);
    end
end

"""
    printed(action::Function) -> Tuple{Any,String}

Call `action`, and return its result with everything that `action` printed to
the standard output and to the standard error.
"""
function printed(action::Function)::Tuple{Any,String}

    path = tempname();
    result = nothing;
    open(path, "w") do io
        redirect_stdout(io) do
            redirect_stderr(io) do
                result = action();
            end
        end
    end

    return (result, read(path, String));
end

"""
    wait_until(condition::Function, seconds::Float64) -> Bool

Call `condition` every 0.05 seconds until it returns `true`, for at most
`seconds` seconds. Returns whether `condition` returned `true`. The wait lets
the local server of the tests answer in the meantime.
"""
function wait_until(condition::Function, seconds::Float64)::Bool

    deadline = time() + seconds;
    while (time() < deadline)
        if (condition() == true)
            return true;
        end
        sleep(0.05);
    end

    return condition();
end

"""
    files_under(folder::String) -> Vector{String}

The path of every file under `folder`, sorted.
"""
function files_under(folder::String)::Vector{String}

    found = String[];
    for (root, _, files) ∈ walkdir(folder)
        for file ∈ files
            push!(found, joinpath(root, file));
        end
    end

    return sort(found);
end

"""
    halt_reason(action::Function) -> String

Call `action`, which must throw a `GdeltRecorderHalt`, and return the reason of
the halt. Returns `""` when `action` throws nothing.
"""
function halt_reason(action::Function)::String

    try
        action();
    catch exception
        if (isa(exception, GdeltRecorderHalt) == true)
            return exception.reason;
        end
        rethrow();
    end

    return "";
end
