using Documenter
using GdeltSDK

DocMeta.setdocmeta!(GdeltSDK, :DocTestSetup, :(using GdeltSDK); recursive = true)

const GITHUB_ACTIONS = get(ENV, "GITHUB_ACTIONS", "false") == "true"

makedocs(;
    modules = [GdeltSDK],
    sitename = "GdeltSDK.jl",
    authors = "Cornell MEng Prediction Markets Team",
    repo = Documenter.Remotes.GitHub("varnerlab", "gdelt-sdk"),
    format = Documenter.HTML(;
        prettyurls = GITHUB_ACTIONS,
        canonical = "https://varnerlab.github.io/gdelt-sdk",
        edit_link = "main",
        # The TV 2.0 and TV AI reference includes 25 models on one page.
        size_threshold_warn = 240 * 1024,
        size_threshold = 256 * 1024,
    ),
    pages = [
        "Home" => "index.md",
        "Getting started" => "getting_started.md",
        "Recorder guide" => "recorder.md",
        "Endpoints" => [
            "DOC 2.0" => "endpoints/doc.md",
            "Context 2.0" => "endpoints/context.md",
            "TV 2.0 and TV AI" => "endpoints/television.md",
            "GKG GeoJSON 1.0" => "endpoints/geo.md",
            "File lists" => "endpoints/filelists.md",
            "Files" => "endpoints/files.md",
            "Lookup tables" => "endpoints/lookup.md",
        ],
        "API reference" => [
            "Client and request errors" => "api/client.md",
            "Building and reading requests" => "api/verbs.md",
            "Response handlers" => "api/handlers.md",
            "Recorder" => "api/recorder.md",
            "Types and column names" => "api/types.md",
        ],
    ],
    checkdocs = :exports,
)

if GITHUB_ACTIONS && get(ENV, "GITHUB_EVENT_NAME", "") == "push"
    deploydocs(;
        repo = "github.com/varnerlab/gdelt-sdk.git",
        devbranch = "main",
    )
end
