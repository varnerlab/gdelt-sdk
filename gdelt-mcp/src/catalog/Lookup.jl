# =============================================================================
# GDELT MCP server: the tool that finds theme codes
# =============================================================================
# The handler of search_themes, followed by _add_lookup_tools!(...), which lists
# the tool's name, description, input schema, and handler.
# =============================================================================

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #
# search_themes: the theme codes of the Global Knowledge Graph that hold a word, the most frequent first. The
# lookup table of GDELT lists the themes by how often they appear, so the rows keep the order of the table -
function _search_themes(arguments::AbstractDict, configuration::AbstractDict)::Dict{String,Any}

    _check_argument_names(arguments, ["word", "first_row"]);
    word = uppercase(_text_argument(arguments, "word"; required = true));
    first_row = _first_row_argument(arguments);

    # the lookup table of the themes, which the server keeps after the first call -
    entry = _find_endpoint(configuration, "ThemesLookup");
    themes = _table(configuration, _endpoint_model(entry, Dict{String,Any}()));

    # the rows whose theme code holds the word -
    rows = Array{Dict{String,Any},1}();
    columns = names(themes);
    for i ∈ 1:DataFrames.nrow(themes)
        if (occursin(word, uppercase(themes[i, "theme"])) == true)
            append!(rows, _rows(themes, i, i, columns));
        end
    end
    return _block(rows, "themes", first_row);
end

# Add the lookup tools to the list of tools -
function _add_lookup_tools!(tools::Array{MyMCPToolModel,1})::Nothing

    properties = Dict{String,Any}();
    properties["word"] = _property("string", "A word, or a part of a word, of the theme code, e.g., ECON, TERROR, or " *
        "HEALTH. Upper and lower case are the same.");
    properties["first_row"] = _first_row_property();
    push!(tools, build(MyMCPToolModel, (name = "search_themes",
        description = "Find the theme codes of the Global Knowledge Graph (GKG) that hold a word, e.g., " *
            "ECON_INFLATION for the word inflation. Returns one row per theme code, with the number of articles " *
            "that carry the theme, the most frequent first. Use a theme code with the theme: operator of " *
            "search_articles, and to read the V2Themes column of get_gkg.",
        inputschema = _input_schema(properties, ["word"]), handler = _search_themes)));

    return nothing;
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
