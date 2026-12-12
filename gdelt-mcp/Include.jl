# =============================================================================
# GDELT MCP server: setup
# =============================================================================
# The server.jl file runs this file when a host starts the server. This file
# finds its own folder, activates the environment of the repository (the
# Project.toml one folder up), and loads the server code.
# =============================================================================

# the folder of this file, so nothing depends on the working directory. The guard makes running this file again harmless -
if !isdefined(@__MODULE__, :GDELT_MCP_ROOT)
    const GDELT_MCP_ROOT = @__DIR__
end

# activate the environment of the repository, the folder above this one, so the server runs with the GDELT SDK
# of the repository. Pkg writes its messages to the standard error stream -
import Pkg
Pkg.activate(dirname(GDELT_MCP_ROOT));

# the server code is wrapped in the GdeltMCP module:
#   src/Types.jl      the MCP tool and server models
#   src/Factory.jl    build(...) for the tools and the server
#   src/Utility.jl    the configuration, the tables that the server keeps, and the CSV file
#   src/Tools.jl      what every tool needs: the arguments, the input schema, and the rows of a result
#   src/Endpoints.jl  the list of the GDELT endpoints, read from the SDK
#   src/Calls.jl      how every tool calls GDELT
#   src/catalog/      the tools of the server, one file for each area: News.jl, Television.jl, Files.jl,
#                     Lookup.jl, and General.jl
#   src/Catalog.jl    the instructions of the server, and build_gdelt_server(...), which collects the tools
#   src/Server.jl     the MCP server
if !isdefined(@__MODULE__, :GdeltMCP)
    include(joinpath(GDELT_MCP_ROOT, "src", "GdeltMCP.jl"))
end
using .GdeltMCP # the server; the leading dot means the module defined here
