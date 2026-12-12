# =============================================================================
# GdeltSDK | the tests of the recorder
# =============================================================================
# The recorder downloads the English GKG file of each 15-minute batch that
# GDELT publishes, and keeps the rows that match the filters of
# config/filters.toml. GKG means Global Knowledge Graph: each row of a GKG file
# describes one news article, in 27 columns separated by tabs.
#
# These tests use small made-up GKG rows, and a pretend GDELT on the local
# server, so no test downloads from GDELT.
# =============================================================================
using GdeltSDK
using Dates
using TOML
using SHA
using CodecZlib
using MD5
using ZipArchives

# the tests of the parts of the recorder that are not in the package yet -
include("recorder_old.jl");

"""
    gkg_row(; url = "", themes = "", persons = "", names = "", extras = "") -> String

A made-up GKG row of 27 columns, with a value in the columns that a test needs:
`DocumentIdentifier` (`url`), `V2Themes` (`themes`), `V2Persons` (`persons`),
`AllNames` (`names`), and `Extras` (`extras`). Every other column is empty.
"""
function gkg_row(; url::String = "", themes::String = "", persons::String = "",
    names::String = "", extras::String = "")::String

    fields = fill("", 27);
    fields[5] = url;
    fields[9] = themes;
    fields[13] = persons;
    fields[24] = names;
    fields[27] = extras;

    return join(fields, '\t');
end

# the filters of the tests: two keywords and one theme -
const TEST_FILTERS = GdeltFilters(
    [GdeltSDK._normalize_words("nfl"), GdeltSDK._normalize_words("Federal Reserve")],
    Set(["TEST_THEME"]), "testversion", UInt8[]);

"""
    row_matches(row::String, filters::GdeltFilters = TEST_FILTERS) -> Bool

Whether the recorder keeps the GKG row `row` under `filters`.
"""
function row_matches(row::String, filters::GdeltFilters = TEST_FILTERS)::Bool
    return GdeltSDK._row_matches(split(row, '\t'), filters);
end

@testset "recorder: which rows match the filters" begin

    # a keyword matches a whole word of the address, and no part of a word -
    @test row_matches(gkg_row(url = "https://example.com/nfl-week-12")) == true
    @test row_matches(gkg_row(url = "https://example.com/inflation-report")) == false

    # a phrase matches inside one name, and never across two names -
    @test row_matches(gkg_row(names = "Federal Reserve,15;Other Name,40")) == true
    @test row_matches(gkg_row(names = "Federal,15;Reserve,40")) == false
    @test row_matches(gkg_row(persons = "Federal Reserve,15")) == true

    # a theme code matches exactly -
    @test row_matches(gkg_row(themes = "TEST_THEME,120;")) == true
    @test row_matches(gkg_row(themes = "TEST_THEME_OTHER,120;")) == false
    @test row_matches(gkg_row(themes = "test_theme,120;")) == false

    # a keyword matches the title of the page -
    @test row_matches(gkg_row(extras = "<PAGE_TITLE>NFL scores</PAGE_TITLE>")) == true
    @test row_matches(gkg_row(extras = "<PAGE_TITLE>Weather</PAGE_TITLE>")) == false

    # a row with nothing to match -
    @test row_matches(gkg_row()) == false
end

@testset "recorder: a keyword that is a number does not match the offset of a name" begin

    numbers = GdeltFilters([GdeltSDK._normalize_words("15")], Set{String}(), "testversion", UInt8[]);

    # the 15 after the comma is where the name is in the article, not a part of the name -
    @test row_matches(gkg_row(names = "Other Name,15"), numbers) == false
    @test row_matches(gkg_row(persons = "Other Name,15"), numbers) == false
    @test row_matches(gkg_row(names = "Area 15,40"), numbers) == true

    # a name with no offset is searched whole -
    @test row_matches(gkg_row(names = "Area 15"), numbers) == true
end

@testset "recorder: the rows of a GKG file" begin

    keep = gkg_row(url = "https://example.com/nfl");
    drop = gkg_row(url = "https://example.com/weather");

    rows = GdeltSDK._filter_rows(Vector{UInt8}(keep * "\n" * drop * "\n" * "a\tb\n"), TEST_FILTERS);
    @test rows.total == 3
    @test rows.malformed == 1
    @test rows.matched == [keep]

    # bytes that are not valid UTF-8, inside the name that holds the keyword. The
    # row matches, and the row is kept with the bytes that GDELT wrote -
    damaged = gkg_row(names = "nfl \xff team,10");
    rows = GdeltSDK._filter_rows(Vector{UInt8}(damaged * "\n"), TEST_FILTERS);
    @test length(rows.matched) == 1
    @test Vector{UInt8}(rows.matched[1]) == Vector{UInt8}(damaged)

    # a file with Windows line endings: a line that holds only a carriage return
    # is a blank line, not a row with the wrong number of columns -
    rows = GdeltSDK._filter_rows(Vector{UInt8}(keep * "\r\n\r\n" * keep * "\r\n"), TEST_FILTERS);
    @test rows.total == 2
    @test rows.malformed == 0
    @test rows.matched == [keep * "\r", keep * "\r"]

    # a file with no row -
    rows = GdeltSDK._filter_rows(Vector{UInt8}("\r\n\n"), TEST_FILTERS);
    @test rows.total == 0
    @test isempty(rows.matched) == true
end

@testset "recorder: the filter file" begin

    path = tempname();

    # a keyword is stored as lower-case words with a space at each end -
    text = "keywords = [\"NBA\", \"Federal-Reserve\"]\n";
    write(path, text);
    filters = GdeltSDK._load_filters(path);
    @test filters.keywords == [" nba ", " federal reserve "]
    @test isempty(filters.themes) == true

    # the version is made from the bytes of the file, and the filters keep those bytes -
    @test filters.source == Vector{UInt8}(text)
    @test filters.version == bytes2hex(sha256(text))[1:12]

    # a keyword with no letter or digit is dropped, and so is an empty theme -
    write(path, "keywords = [\"\", \"--\", \"nfl\"]\nthemes = [\"\", \" \", \"ECON_INFLATION\"]\n");
    filters = GdeltSDK._load_filters(path);
    @test filters.keywords == [" nfl "]
    @test filters.themes == Set(["ECON_INFLATION"])

    # a file with nothing to search for is refused, and the message names the file -
    for text ∈ ["keywords = [\"\", \"--\"]\nthemes = []\n", "themes = [\"\"]\n", "", "keywords = \"nfl\"\n",
        "keywords = [1, 2]\n", "themes = \"ECON_INFLATION\"\n"]
        write(path, text);
        @test_throws ArgumentError GdeltSDK._load_filters(path)
        message = "";
        try
            GdeltSDK._load_filters(path);
        catch exception
            message = sprint(showerror, exception);
        end
        @test occursin(path, message) == true
    end

    # a file that is not TOML is refused -
    write(path, "keywords = [\n");
    @test_throws ArgumentError GdeltSDK._load_filters(path)
end
