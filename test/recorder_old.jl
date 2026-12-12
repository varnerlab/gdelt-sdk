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
