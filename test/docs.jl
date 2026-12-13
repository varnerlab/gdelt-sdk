# =============================================================================
# GdeltSDK | the README and the documentation site
# =============================================================================
# The README and the pages of docs/src/ name the endpoint models, the scripts,
# and the commands of this repository. The tests of this file check those names
# against the package and against the files of the repository, so that an
# endpoint model that is added later cannot be left out of the documentation.
# The tests read files only. Building the site is a separate command:
#
#   julia --project=docs docs/make.jl
# =============================================================================
using GdeltSDK

const DOCS_ROOT = dirname(@__DIR__);

# the areas of endpoints, as the README names them, with the abstract type of each area -
const README_AREAS = [
    (label = "DOC 2.0", type = AbstractGdeltDocEndpointModel),
    (label = "Context 2.0", type = AbstractGdeltContextEndpointModel),
    (label = "TV 2.0 and TV AI", type = AbstractGdeltTelevisionEndpointModel),
    (label = "GKG GeoJSON 1.0", type = AbstractGdeltGeoEndpointModel),
    (label = "File lists", type = AbstractGdeltFileListEndpointModel),
    (label = "Files", type = AbstractGdeltFileEndpointModel),
    (label = "Lookup tables", type = AbstractGdeltLookupEndpointModel),
];

"""
    exported_models() -> Vector{Any}

Every endpoint model that the package exports, found by reflection.
"""
function exported_models()::Vector{Any}

    models = Any[];
    for name ∈ names(GdeltSDK)
        value = getfield(GdeltSDK, name);
        if (isa(value, Type) == true && isabstracttype(value) == false && value <: AbstractGdeltEndpointModel)
            push!(models, value);
        end
    end

    return models;
end

"""
    code_commands(text::String) -> Vector{String}

The `julia` commands of a Markdown text: each line of a fenced code block that
starts with `julia `, and each inline code span that starts with `julia `.
"""
function code_commands(text::String)::Vector{String}

    commands = String[];

    # the lines of the fenced code blocks -
    fenced = false;
    for line ∈ split(text, '\n')
        if (startswith(line, "```") == true)
            fenced = !fenced;
            continue;
        end
        if (fenced == true && startswith(strip(line), "julia ") == true)
            push!(commands, String(strip(line)));
        end
    end

    # the inline code spans -
    for found ∈ eachmatch(r"`(julia [^`]*)`", text)
        push!(commands, String(found.captures[1]));
    end

    return commands;
end

"""
    named_paths(text::String) -> Vector{String}

The files and folders of the repository that a Markdown text names: every word
that starts with one of the top folders of the repository and a slash. A path
with a `<` is a pattern, e.g. `matches/<version>/`, and is left out.
"""
function named_paths(text::String)::Vector{String}

    paths = String[];
    for found ∈ eachmatch(r"(?<![A-Za-z0-9_./<>-])((?:scripts|config|src|test|docs|gdelt-mcp|\.github)/[A-Za-z0-9_./<>-]*)", text)
        path = String(rstrip(found.captures[1], ['.', ',', ':', ')']));
        if (occursin('<', path) == false)
            push!(paths, path);
        end
    end

    return unique(paths);
end

@testset "docs: the README" begin

    readme = read(joinpath(DOCS_ROOT, "README.md"), String);
    lines = split(readme, '\n');

    # the table of the areas gives the number of endpoint models of each area -
    models = exported_models();
    @testset "$(area.label)" for area ∈ README_AREAS
        number = count(model -> model <: area.type, models);
        rows = filter(line -> startswith(line, "| $(area.label) |"), lines);
        @test length(rows) == 1
        if (length(rows) == 1)
            @test endswith(strip(rows[1]), "| $(number) |")
        end
    end
    @test occursin("$(length(models)) endpoint models", readme) == true

    # the scripts moved from bin/ to scripts/: one sentence says so, and no other line names bin/ -
    old_folder = filter(line -> occursin("bin/", line), lines);
    @test length(old_folder) == 1
    @test occursin("bash scripts/launchd.sh install", join(old_folder, "\n")) == true

    # a command is the full command -
    commands = code_commands(readme);
    @test length(commands) >= 6
    @testset "$(command)" for command ∈ commands
        @test startswith(command, "julia --project=. --startup-file=no ") || startswith(command, "julia --project=docs ")
    end

    # every file and folder that the README names is in the repository -
    @testset "$(path)" for path ∈ named_paths(readme)
        @test ispath(joinpath(DOCS_ROOT, path)) == true
    end
end
