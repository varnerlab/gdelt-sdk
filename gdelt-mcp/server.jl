# =============================================================================
# GDELT MCP server: the program that a host starts
# =============================================================================
# A host, e.g., Claude Code or the Codex command-line tool, starts this file as
# a subprocess, e.g.,
#
#   julia --startup-file=no --project=. gdelt-mcp/server.jl
#
# and then talks to it over the standard input and output of the subprocess.
# The standard output is reserved for MCP messages. Julia, Pkg, and the GDELT
# SDK write their own messages, e.g., "Activating project ...", to the standard
# error stream.
# =============================================================================

# activate the environment of the repository, and load the server code -
include(joinpath(@__DIR__, "Include.jl"));
import GdeltSDK

# one client for the whole server, so that the pacing of the client, 5 seconds between two requests to the query
# APIs of GDELT, holds across tool calls. The download_data tool writes its CSV files to gdelt-mcp/downloads, or
# to the folder that GDELT_MCP_DOWNLOADS names -
configuration = server_configuration(GdeltSDK.GdeltClient(); downloads = downloads_path(GDELT_MCP_ROOT));

# build the server, and run its loop until the client closes the connection -
server = build_gdelt_server(configuration);
serve(server; input = stdin, output = stdout);
