# =============================================================================
# GdeltSDK | the filters of the recorder
# =============================================================================
# The recorder keeps a row of a GKG file when the row matches the filters of
# config/filters.toml. GKG means Global Knowledge Graph: each row of a GKG file
# describes one news article, in 27 columns separated by tabs.
#
# A filter file holds two lists:
#
#   keywords   words or phrases. A keyword matches a row when the keyword is in
#              the address of the article, in the title of the page, or in one
#              name of a person or an organization, as whole words, in any case.
#   themes     GDELT theme codes, e.g. ECON_INFLATION. A theme matches a row
#              when the row holds exactly that code.
#
# A row is kept when any one keyword or theme matches. A kept row is saved with
# the bytes that GDELT wrote.
# =============================================================================

# --- TYPES BELOW HERE ----------------------------------------------------------------------------------------- #
"""
    struct GdeltFilters

The filters of the recorder, as the recorder reads them from `config/filters.toml`.

### Fields
- `keywords::Vector{String}`: the keywords, each as lower-case words with one space between two words and one space at each end, e.g. `" federal reserve "`.
- `themes::Set{String}`: the GDELT theme codes, e.g. `"ECON_INFLATION"`.
- `version::String`: the first 12 hexadecimal digits of the SHA-256 hash of `source`. The recorder saves the matching rows of each version in a folder of its own, so any edit of the filter file, even to a comment, starts a new folder.
- `source::Vector{UInt8}`: the bytes of the filter file. The recorder saves these bytes beside the matching rows, as `filters.toml`.
"""
struct GdeltFilters
    keywords::Vector{String}
    themes::Set{String}
    version::String
    source::Vector{UInt8}
end
# --- TYPES ABOVE HERE ----------------------------------------------------------------------------------------- #

# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the number of columns of a GKG row -
const _GKG_COLUMN_COUNT = length(GDELT_GKG_COLUMNS);

# the columns of a GKG row that the recorder searches, counted from 1. The tone
# of the article is in column 16, V2Tone: the recorder does not search the
# tone, and saves the tone with the rest of a matching row -
const _GKG_URL_COLUMN = 5;                # DocumentIdentifier, the address of the article
const _GKG_THEME_COLUMNS = (8, 9);        # Themes and V2Themes
const _GKG_NAME_COLUMNS = (13, 15, 24);   # V2Persons, V2Organizations, and AllNames
const _GKG_EXTRAS_COLUMN = 27;            # Extras, which holds the title of the page

# the title of the page, inside the Extras column -
const _GKG_PAGE_TITLE = r"<PAGE_TITLE>(.*?)</PAGE_TITLE>";

# the keys of config/filters.toml -
const _FILTER_KEYS = ["keywords", "themes"];

"""
    _clean_search_text(text::AbstractString) -> String

Replace each character of `text` that is not valid UTF-8 with a space, so that
searching `text` cannot fail. The recorder searches the cleaned text, and saves
the row with the bytes that GDELT wrote.
"""
function _clean_search_text(text::AbstractString)::String

    if (isvalid(text) == true)
        return String(text);
    end

    cleaned = IOBuffer();
    for character ∈ text
        if (isvalid(character) == true)
            print(cleaned, character);
        else
            print(cleaned, ' ');
        end
    end

    return String(take!(cleaned));
end

"""
    _normalize_words(text::AbstractString) -> String

Turn `text` into lower-case words, with one space between two words and one
space at each end. Every run of characters that are not letters or digits
becomes one space. For example, `"NFL-Week 12!"` becomes `" nfl week 12 "`.

The space at each end makes a search match whole words only: `" nfl "` is not
inside `" inflation report "`.
"""
function _normalize_words(text::AbstractString)::String

    words = replace(lowercase(_clean_search_text(text)), r"[^\p{L}\p{N}]+" => " ");

    return string(" ", strip(words), " ");
end

"""
    _has_keyword(text::AbstractString, filters::GdeltFilters) -> Bool

Whether any keyword of `filters` is in `text`, as a whole word or a whole phrase.
"""
function _has_keyword(text::AbstractString, filters::GdeltFilters)::Bool

    words = _normalize_words(text);
    for keyword ∈ filters.keywords
        if (occursin(keyword, words) == true)
            return true;
        end
    end

    return false;
end

"""
    _name_of_entry(entry::AbstractString) -> AbstractString

The name of one entry of the `V2Persons`, `V2Organizations`, or `AllNames`
column. GDELT writes an entry as the name, a comma, and the character offset of
the name in the article, e.g. `"Federal Reserve,152"`. The offset is not a part
of the name, so a keyword such as `"152"` must not match the offset. An entry
with no offset is returned whole.
"""
function _name_of_entry(entry::AbstractString)::AbstractString

    comma = findlast(',', entry);
    if (isnothing(comma) == true)
        return entry;
    end

    # only digits after the last comma: the offset -
    offset = SubString(entry, nextind(entry, comma));
    if (isempty(offset) == false && all(isdigit, offset) == true)
        return SubString(entry, firstindex(entry), prevind(entry, comma));
    end

    return entry;
end

"""
    _filter_strings(config::AbstractDict, key::String, path::AbstractString) -> Vector{String}

The list of strings under `key` in the filter file `path`, or an empty list
when the file does not hold `key`.

### Throws
- `ArgumentError`: when the value under `key` is not a list of strings. The message names `path` and `key`.
"""
function _filter_strings(config::AbstractDict, key::String, path::AbstractString)::Vector{String}

    if (haskey(config, key) == false)
        return String[];
    end

    value = config[key];
    if (isa(value, AbstractVector) == false)
        throw(ArgumentError("The filter file $(path) cannot be used: the key `$(key)` must be a list " *
            "of strings, e.g. $(key) = [\"inflation\"]."));
    end

    strings = String[];
    for item ∈ value
        if (isa(item, AbstractString) == false)
            throw(ArgumentError("The filter file $(path) cannot be used: the key `$(key)` holds " *
                "$(repr(item)), which is not a string."));
        end
        push!(strings, String(item));
    end

    return strings;
end

"""
    _load_filters(path::AbstractString) -> GdeltFilters

Read the filter file `path`. The file is read once: the version of the filters
is the hash of the same bytes that the filters keep in `source`.

A keyword with no letter and no digit is dropped, because such a keyword
matches almost any text. A theme that is empty is dropped, because an empty
theme matches a row with no theme. A key that is not `keywords` or `themes` is
an error, because a misspelled key, e.g. `keyword`, would leave its filter
empty without a word.

### Arguments
- `path::AbstractString`: the path of the filter file, a TOML file with the keys `keywords` and `themes`. Each key is optional, and each holds a list of strings.

### Returns
- `GdeltFilters`: the filters.

### Throws
- `ArgumentError`: when the file is not TOML, when the file holds a key that is not `keywords` or `themes`, when `keywords` or `themes` is not a list of strings, or when no keyword and no theme is left to search for. The message names `path`.
"""
function _load_filters(path::AbstractString)::GdeltFilters

    # one read: these bytes are hashed, parsed, and kept -
    source = read(path);

    config = TOML.tryparse(String(copy(source)));
    if (isa(config, TOML.ParserError) == true)
        throw(ArgumentError("The filter file $(path) cannot be used: the file is not valid TOML. " *
            sprint(showerror, config)));
    end

    # a key that is not a filter is most often a filter that was misspelled, and the
    # recorder would save no row for it without a word -
    for key ∈ sort(collect(keys(config)))
        if (in(key, _FILTER_KEYS) == false)
            throw(ArgumentError("The filter file $(path) cannot be used: the file holds the key `$(key)`, " *
                "which is not a filter. The filters are $(join(_FILTER_KEYS, ", "))."));
        end
    end

    # the keywords, as words -
    keywords = String[];
    for keyword ∈ _filter_strings(config, "keywords", path)
        words = _normalize_words(keyword);
        if (isempty(strip(words)) == false)
            push!(keywords, words);
        end
    end

    # the theme codes -
    themes = Set{String}();
    for theme ∈ _filter_strings(config, "themes", path)
        code = strip(theme);
        if (isempty(code) == false)
            push!(themes, String(code));
        end
    end

    if (isempty(keywords) == true && isempty(themes) == true)
        throw(ArgumentError("The filter file $(path) cannot be used: the file holds no keyword and " *
            "no theme to search for."));
    end

    version = bytes2hex(sha256(source))[1:12];

    return GdeltFilters(keywords, themes, version, source);
end

"""
    _row_matches(fields::AbstractVector{<:AbstractString}, filters::GdeltFilters) -> Bool

Whether the recorder keeps one GKG row. The row is kept as soon as one check
passes: a theme code of the row is in `filters.themes`, or a keyword of
`filters` is in one name of the row, in the address of the article, or in the
title of the page.

### Arguments
- `fields::AbstractVector{<:AbstractString}`: the 27 columns of the row.
- `filters::GdeltFilters`: the filters.

### Returns
- `Bool`: `true` when the row matches.
"""
function _row_matches(fields::AbstractVector{<:AbstractString}, filters::GdeltFilters)::Bool

    # check 1: the theme codes. The entries are separated by ";", and the theme
    # code of an entry is the part before the first ",". The code must match
    # exactly, upper and lower case included -
    for column ∈ _GKG_THEME_COLUMNS
        for entry ∈ eachsplit(fields[column], ';')
            theme = first(eachsplit(entry, ','));
            if (in(theme, filters.themes) == true)
                return true;
            end
        end
    end

    # check 2: the keywords in the persons, the organizations, and all names.
    # One name at a time, so that a phrase cannot span two names -
    for column ∈ _GKG_NAME_COLUMNS
        for entry ∈ eachsplit(fields[column], ';')
            if (_has_keyword(_name_of_entry(entry), filters) == true)
                return true;
            end
        end
    end

    # check 3: the keywords in the address of the article -
    if (_has_keyword(fields[_GKG_URL_COLUMN], filters) == true)
        return true;
    end

    # check 4: the keywords in the title of the page, when the Extras column holds a title -
    title = match(_GKG_PAGE_TITLE, _clean_search_text(fields[_GKG_EXTRAS_COLUMN]));
    if (isnothing(title) == true)
        return false;
    end

    return _has_keyword(title.captures[1], filters);
end

"""
    _filter_rows(data::Vector{UInt8}, filters::GdeltFilters) -> NamedTuple

Go through every line of an unzipped GKG file, and collect the rows that match
`filters`.

### Arguments
- `data::Vector{UInt8}`: the bytes of the unzipped GKG file.
- `filters::GdeltFilters`: the filters.

### Returns
- `NamedTuple`: with the fields:
    - `matched::Vector{SubString{String}}`: the matching rows, each with the bytes that GDELT wrote, without the line feed.
    - `total::Int`: the number of rows of the file. A blank line, which holds nothing or only a carriage return, is not a row.
    - `malformed::Int`: the number of rows that do not have 27 columns. A malformed row is never in `matched`.
"""
function _filter_rows(data::Vector{UInt8}, filters::GdeltFilters)::NamedTuple

    text = String(copy(data));

    matched = SubString{String}[];
    total = 0;
    malformed = 0;
    for line ∈ eachsplit(text, '\n')

        # a blank line, also in a file with Windows line endings -
        if (isempty(line) == true || line == "\r")
            continue;
        end
        total += 1;

        fields = split(line, '\t');
        if (length(fields) != _GKG_COLUMN_COUNT)
            malformed += 1;
        elseif (_row_matches(fields, filters) == true)
            push!(matched, line);
        end
    end

    return (matched = matched, total = total, malformed = malformed);
end
# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
