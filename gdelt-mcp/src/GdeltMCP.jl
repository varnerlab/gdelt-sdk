module GdeltMCP

    # load external packages -
    import GdeltSDK # the GDELT SDK: one endpoint model for each endpoint, and api(...) for the calls
    import JSON # read and write JSON text: the MCP messages
    import Dates # the time in the name of a downloaded file, and the times in the arguments of a call
    import DataFrames # the GDELT SDK returns each table as a DataFrame

    # what do we want to export?
    export MyMCPToolModel, MyMCPServerModel
    export server_configuration, downloads_path
    export process_message, serve, build_gdelt_server

    # load my codes. The GDELT calls go through the GdeltSDK package -
    include("Types.jl")     # the MCP tool and server models
    include("Factory.jl")   # build(...) for tools and servers
    include("Utility.jl")   # the configuration, the tables that the server keeps, and the CSV file
    include("Tools.jl")     # what every tool needs: the arguments, the input schema, and the rows of a result
    include("Endpoints.jl") # the list of the endpoints, read from the SDK, and the step from JSON arguments to an endpoint model
    include("Calls.jl")     # how every tool calls GDELT: one block of the table of an endpoint
    include(joinpath("catalog", "News.jl"))       # the tools that search the news: articles, timelines, tone, and sentences
    include(joinpath("catalog", "Television.jl")) # the tools that search television news, and list its stations
    include(joinpath("catalog", "Files.jl"))      # the tools that read the newest GDELT 2.0 files: events, mentions, and the GKG
    include(joinpath("catalog", "Lookup.jl"))     # the tool that finds theme codes
    include(joinpath("catalog", "General.jl"))    # the tools that reach every endpoint, and the download tool
    include("Catalog.jl")   # the instructions of the server, and build_gdelt_server(...), which collects the tools
    include("Server.jl")    # the MCP server: process one message, and the server loop
end
