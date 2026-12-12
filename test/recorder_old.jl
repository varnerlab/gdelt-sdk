# Tests for the GDELT recorder. They use small made-up data, so they do not
# download anything from GDELT. Run from the gdelt-sdk folder:
#   julia --project=. test/runtests.jl
using Test, Dates, TOML, SHA
using CodecZlib, MD5, ZipArchives

include(joinpath(@__DIR__, "..", "src", "GdeltRecorder.jl"))
using .GdeltRecorder
const G = GdeltRecorder

@testset "main" begin
    root = mktempdir()
    mkpath(joinpath(root, "config"))
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT)
    write(joinpath(root, "config", "settings.toml"),
          "data_dir = \"out\"\nwarn_free_gb = 0\nstop_free_gb = 0\n")
    data = joinpath(root, "out")

    # A run of zero seconds starts, does no cycle and finishes (no internet needed).
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "finished"
    @test !isfile(G.pid_path(data))

    # A filter file with no keywords halts: exit code 0, so no restart loop.
    write(joinpath(root, "config", "filters.toml"), "keywords = []\n")
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "halted"
    @test !isfile(G.pid_path(data))

    # An argument that is not a number is a halt with a short message.
    @test G.main(root, ["soon"]) == 0

    # A lock file naming a process that is not the recorder is stale, so this run proceeds.
    write(joinpath(root, "config", "filters.toml"), FILTER_TEXT)
    write(G.pid_path(data), "99999999\n")
    @test G.main(root, ["0"]) == 0
    @test read_beat(data)["state"] == "finished"
    @test !isfile(G.pid_path(data))
end

# --- The watchdog is a script, so load it as a module of its own.

module WatchdogForTests
    include(joinpath(@__DIR__, "..", "bin", "watchdog.jl"))
end

@testset "watchdog" begin
    W = WatchdogForTests
    dir = mktempdir()
    now_unix = 1_000_000.0
    beat(fields...) = begin
        G.write_atomic(G.heartbeat_path(dir),
                       sprint(io -> TOML.print(io, Dict{String,Any}(fields...))))
        W.check(dir; now_unix = now_unix)
    end

    @test !W.check(dir; now_unix = now_unix)[1]     # no heartbeat file yet

    @test beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 600)[1]
    @test beat("state" => "working", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 100)[1]
    @test beat("state" => "retrying", "unix" => now_unix - 30, "last_batch_unix" => now_unix - 100)[1]
    # Heartbeat too old: dead or stuck
    @test !beat("state" => "waiting", "unix" => now_unix - 500, "last_batch_unix" => now_unix - 600)[1]
    # No batch finished for over 45 minutes
    @test !beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 3000)[1]
    @test beat("state" => "stopped", "unix" => now_unix - 99999)[1]
    @test beat("state" => "finished", "unix" => now_unix - 99999)[1]
    @test !beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")[1]
    @test !beat("state" => "crashed", "unix" => now_unix - 5)[1]

    healthy, lines = beat("state" => "halted", "unix" => now_unix - 5, "reason" => "Disk is full.")
    @test any(line -> occursin("Disk is full.", line), lines)

    # Missing batches are mentioned.
    _, lines = beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 60,
                    "counters" => Dict{String,Any}("batches_given_up" => 2))
    @test any(line -> occursin("2 batch(es) are missing", line), lines)

    # Warnings from the log are shown.
    G.append_line(joinpath(dir, "logs", "recorder.log"), "2026-12-07T10:00:00.000Z WARN Test warning")
    _, lines = beat("state" => "waiting", "unix" => now_unix - 5, "last_batch_unix" => now_unix - 60)
    @test any(line -> occursin("Test warning", line), lines)
end
