# =============================================================================
# GdeltSDK | the utilities
# =============================================================================
# The functions that turn the bytes of a GDELT file into a table. A GDELT file
# is packed (a zip with one file in it, or a gzip file), and what it holds is
# text: rows of tab-delimited fields, or a list of file addresses.
#
# GDELT's files are not always clean. A row can lack a field, and a field can
# hold bytes that are not valid UTF-8. A damaged row is left out of the table
# and counted, and a bad byte is replaced, so that one damaged row does not
# lose the other rows of a file.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the forms of the time that starts the name of a GDELT file: a quarter hour or
# a minute, a day, a month, and a year -
const _GDELT_STAMP_FORMAT = dateformat"yyyymmddHHMMSS";
const _GDELT_DATE_FORMAT = dateformat"yyyymmdd";
const _GDELT_MONTH_FORMAT = dateformat"yyyymm";
const _GDELT_YEAR_FORMAT = dateformat"yyyy";

# === UNPACKING A FILE BELOW HERE ============================================ #
"""
    _unzip_single(bytes::Vector{UInt8}) -> Vector{UInt8}

The bytes of the one file that the zip `bytes` holds. Every zip that GDELT
publishes holds one file.

### Throws
- `ArgumentError`: when the zip holds no file, or more than one file.
"""
function _unzip_single(bytes::Vector{UInt8})::Vector{UInt8}

    reader = ZipReader(bytes);

    return zip_readentry(reader, _single_entry_name(reader));
end

"""
    _single_entry_name(reader::ZipReader) -> String

Read the name of the only file in a GDELT ZIP archive. An archive with any
other number of entries raises an `ArgumentError`.
"""
function _single_entry_name(reader::ZipReader)::String

    names = zip_names(reader);
    if (length(names) != 1)
        throw(ArgumentError("a GDELT zip holds one file, and this zip holds $(length(names))."));
    end

    return only(names);
end

"""
    _gunzip(bytes::Vector{UInt8}) -> Vector{UInt8}

The bytes that the gzip file `bytes` holds.
"""
function _gunzip(bytes::Vector{UInt8})::Vector{UInt8}

    return transcode(GzipDecompressor, bytes);
end

"""
    _valid_text(bytes::Vector{UInt8}) -> String

The text of `bytes`, where each run of bytes that is not valid UTF-8 becomes
the replacement character `'\\ufffd'`. The text that this function returns is
always valid UTF-8, so every later step can split and search the text safely.
"""
function _valid_text(bytes::Vector{UInt8})::String

    text = String(copy(bytes));
    if (isvalid(text) == true)
        return text;
    end

    # copy the text, one character at a time -
    buffer = IOBuffer();
    for character ∈ text
        if (isvalid(character) == true)
            print(buffer, character);
        else
            print(buffer, '�');
        end
    end

    return String(take!(buffer));
end

# === UNPACKING A FILE ABOVE HERE ============================================ #

# === A TAB-DELIMITED TABLE BELOW HERE ======================================= #
"""
    _tabbed_table(text::String, columns::Vector{String}) -> DataFrame

The table of a tab-delimited GDELT file: one row per line of `text`, and one
`String` column per name in `columns`. A blank line is not a row, and the `\\r`
that ends a line of some files is dropped.

A line whose number of fields is not `length(columns)` is a damaged row. A
damaged row is left out of the table, and the number of damaged rows is stored
in the metadata of the table: read it with `metadata(table, "malformed_rows")`.
"""
function _tabbed_table(text::String, columns::Vector{String})::DataFrame

    number_of_columns = length(columns);

    # one list of fields per column -
    values = Vector{Vector{String}}();
    for _ ∈ 1:number_of_columns
        push!(values, String[]);
    end

    malformed_rows = 0;
    for line ∈ eachsplit(text, '\n')

        row = rstrip(line, '\r');
        if (isempty(row) == true)
            continue;
        end

        # a row with another number of fields cannot be put under the columns -
        fields = split(row, '\t');
        if (length(fields) != number_of_columns)
            malformed_rows += 1;
            continue;
        end

        for index ∈ 1:number_of_columns
            push!(values[index], String(fields[index]));
        end
    end

    table = DataFrame();
    for index ∈ 1:number_of_columns
        table[!, columns[index]] = values[index];
    end
    metadata!(table, "malformed_rows", malformed_rows; style = :note);

    return table;
end

"""
    _parse_columns!(table::DataFrame, kinds::Dict{String,DataType}) -> DataFrame

Turn the text of some columns of `table` into numbers. Each key of `kinds` is
the name of a column, and its value is `Int64` or `Float64`. A field that is
empty becomes `missing`, because GDELT leaves a field empty when it has no
value. A field that is not a number also becomes `missing`, so that one bad
field does not lose a file. A column that `kinds` does not name stays text, and
a name in `kinds` that is not a column of `table` is skipped.
"""
function _parse_columns!(table::DataFrame, kinds::Dict{String,DataType})::DataFrame

    for (name, kind) ∈ kinds

        if (in(name, names(table)) == false)
            continue;
        end

        numbers = Vector{Union{Missing,kind}}();
        for field ∈ table[!, name]
            number = tryparse(kind, field);
            if (isnothing(number) == true)
                push!(numbers, missing);
            else
                push!(numbers, number);
            end
        end
        table[!, name] = numbers;
    end

    return table;
end

"""
    _archive_width(text::String, widths) -> Int

Choose the supported row width found most often in a headerless archive. The
order of `widths` breaks ties and supplies the schema of an empty file.
"""
function _archive_width(text::String, widths)::Int

    counts = zeros(Int, length(widths));
    for line ∈ eachsplit(text, '\n')
        width = count(isequal('\t'), line) + 1;
        index = findfirst(isequal(width), widths);
        if (isnothing(index) == false)
            counts[index] += 1;
        end
    end

    return widths[argmax(counts)];
end

"""
    _without_header(text::String, columns::Vector{String}) -> String

The rows of a tab-delimited GDELT file that starts with a header row, without
the header row. The header row has to hold the names in `columns`, so that a
change of GDELT's columns is an error and not a table with wrong names.

### Throws
- `GdeltError`: when the first line of `text` is not the names in `columns`, joined by tabs.
"""
function _without_header(text::String, columns::Vector{String})::String

    # the first line, and where it ends -
    line_end = findfirst(isequal('\n'), text);
    header = text;
    rest = "";
    if (isnothing(line_end) == false)
        header = text[1:prevind(text, line_end)];
        rest = text[nextind(text, line_end):end];
    end

    if (rstrip(header, '\r') != join(columns, '\t'))
        throw(GdeltError(200, "", "the file starts with the row $(repr(first(header, 200))), which is " *
            "not the header row of this kind of file: $(join(columns, ", ")). GDELT may have changed the columns."));
    end

    return rest;
end

# === A TAB-DELIMITED TABLE ABOVE HERE ======================================= #

# === A FILE LIST BELOW HERE ================================================= #
"""
    _file_name(address::AbstractString) -> String

The last part of an address, which is the name of the file, e.g.
`"20261212143000.gkg.csv.zip"`.
"""
function _file_name(address::AbstractString)::String

    return String(last(split(address, '/')));
end

"""
    _file_time(name::AbstractString) -> Union{Nothing,DateTime}

The start of the period that a GDELT file covers, in UTC, read from the digits
that start the name of the file: 14 digits `yyyymmddHHMMSS`, 8 digits
`yyyymmdd` for a file of a day, 6 digits `yyyymm` for a file of a month, or 4
digits `yyyy` for a file of a year. A name that holds a range of years, e.g.
`GDELT.MASTERREDUCEDV2.1979-2013.zip`, has the time of the first year. A file of
one show of television or radio news, e.g.
`BBC_World_Service_20200601_000000.1gram.txt.gz`, has the time that the show
started, which follows the name of the station. The function returns `nothing`
for any other name.
"""
function _file_time(name::AbstractString)::Union{Nothing,DateTime}

    # a file of one show is named for the station, the day, and the time that
    # the show started, e.g. BBC_World_Service_20200601_000000.1gram.txt.gz -
    show = match(r"_([0-9]{8})_([0-9]{6})", name);
    if (isnothing(show) == false)
        return tryparse(DateTime, show.captures[1] * show.captures[2], _GDELT_STAMP_FORMAT);
    end

    # the digits that start the name -
    found = match(r"^[0-9]+", name);
    if (isnothing(found) == true)

        # no digits at the start: a range of years, e.g. 1979-2013 -
        range = match(r"([0-9]{4})-[0-9]{4}", name);
        if (isnothing(range) == true)
            return nothing;
        end
        return tryparse(DateTime, range.captures[1], _GDELT_YEAR_FORMAT);
    end
    digits = found.match;

    if (length(digits) == 14)
        return tryparse(DateTime, digits, _GDELT_STAMP_FORMAT);
    end

    if (length(digits) == 8)
        return tryparse(DateTime, digits, _GDELT_DATE_FORMAT);
    end

    if (length(digits) == 6)
        return tryparse(DateTime, digits, _GDELT_MONTH_FORMAT);
    end

    if (length(digits) == 4)
        return tryparse(DateTime, digits, _GDELT_YEAR_FORMAT);
    end

    return nothing;
end

"""
    _file_list_entry(line::AbstractString)

One line of a GDELT file list, as the named tuple
`(time, url, name, size, md5)`, or `nothing` for a line that does not name a
file. A line is `<size> <md5> <url>`, or `<url>` alone, and then the `size` and
the `md5` are `missing`. A `-` in the place of the size or of the hash also
gives `missing`; [`_joined_list_text`](@ref) writes such lines.
"""
function _file_list_entry(line::AbstractString)

    parts = split(strip(line), ' '; keepempty = false);

    size = missing;
    md5 = missing;
    address = "";
    if (length(parts) == 3)

        if (parts[1] != "-")
            size = tryparse(Int64, parts[1]);
            if (isnothing(size) == true)
                return nothing;
            end
        end

        if (parts[2] != "-")
            md5 = String(parts[2]);
        end
        address = String(parts[3]);

    elseif (length(parts) == 1)
        address = String(parts[1]);
    else
        return nothing;
    end

    # a file has an address, and a name that starts with its time -
    if (occursin("://", address) == false)
        return nothing;
    end
    name = _file_name(address);
    time = _file_time(name);
    if (isnothing(time) == true)
        return nothing;
    end

    return (time = time, url = address, name = name, size = size, md5 = md5);
end

"""
    _file_list_table(text::String) -> DataFrame

The table of a GDELT file list, with one row per file and the columns:
- `time::DateTime`: the time that starts the name of the file, in UTC.
- `url::String`: the address of the file, as GDELT wrote it.
- `name::String`: the name of the file, which is the last part of its address.
- `size::Union{Missing,Int64}`: the size of the file in bytes, or `missing` when the list does not give sizes.
- `md5::Union{Missing,String}`: the MD5 hash of the file, or `missing` when the list does not give hashes.

A nonempty list must contain at least one recognizable file. Individual
damaged lines are skipped.
"""
function _file_list_table(text::String)::DataFrame

    return _file_list_table(eachsplit(text, '\n'), nothing, nothing);
end

"""
    _file_list_table(lines, start, stop) -> DataFrame

Parse the inventory once, keeping each file between the optional inclusive
UTC bounds. The table is empty when every file falls outside the window.
"""
function _file_list_table(lines, start::Union{Nothing,DateTime}, stop::Union{Nothing,DateTime})::DataFrame

    table = DataFrame(time = DateTime[], url = String[], name = String[],
        size = Union{Missing,Int64}[], md5 = Union{Missing,String}[]);
    first_unrecognized = "";
    has_file = false;
    for line ∈ lines
        entry = _file_list_entry(line);
        if (isnothing(entry) == true)
            if (isempty(first_unrecognized) == true)
                first_unrecognized = first(strip(line), _MESSAGE_LENGTH);
            end
            continue;
        end
        has_file = true;
        if (_in_file_window(entry.time, start, stop) == true)
            push!(table, entry);
        end
    end

    if (has_file == false && isempty(first_unrecognized) == false)
        throw(GdeltError(200, "", "no file entries in the inventory: $(first_unrecognized)"));
    end

    return table;
end

"""
    _in_file_window(time::DateTime, start, stop) -> Bool

Return whether a file time falls within the closed interval from `start` to
`stop`. Either end can be `nothing` for an open bound.
"""
function _in_file_window(time::DateTime, start::Union{Nothing,DateTime}, stop::Union{Nothing,DateTime})::Bool

    if (isnothing(start) == false && time < start)
        return false;
    end
    if (isnothing(stop) == false && time > stop)
        return false;
    end

    return true;
end

"""
    _v1_inventory(text::String, source_url::String; checksums::Bool) -> OrderedDict{String,String}

Read one GDELT 1.0 checksum or size inventory in publication order. The first
valid entry for a filename wins. Blank inventories are allowed. If a nonblank
response contains no recognizable archive entry, raise a `GdeltError` naming
that inventory and including an excerpt of the response.
"""
function _v1_inventory(text::String, source_url::String; checksums::Bool)::OrderedDict{String,String}

    fields = r"^([0-9]+)[ \t]+([^\s/]+\.zip)\z"i;
    if (checksums == true)
        fields = r"^([0-9a-f]{32})[ \t]+([^\s/]+\.zip)\z"i;
    end
    entries = OrderedDict{String,String}();
    for line ∈ eachsplit(text, '\n')
        parts = match(fields, strip(line));
        if (isnothing(parts) == false)
            value, name = parts.captures;
            if (checksums == false && isnothing(tryparse(Int64, value)) == true)
                continue;
            end
            if (isnothing(_file_time(name)) == false && haskey(entries, name) == false)
                entries[String(name)] = String(value);
            end
        end
    end
    if (isempty(entries) == true && isempty(strip(text)) == false)
        excerpt = first(strip(text), _MESSAGE_LENGTH);
        throw(GdeltError(200, source_url, "no file entries in the inventory: $(excerpt)"));
    end

    return entries;
end

"""
    _joined_list_text(hashes, sizes, folder_url::String) -> String

Join parsed V1 inventories as `<size> <md5> <url>` lines. Files from the
checksum inventory appear first, followed by files found only in the size
inventory. A missing checksum or size is written as `-`.
"""
function _joined_list_text(hashes::OrderedDict{String,String}, sizes::OrderedDict{String,String},
    folder_url::String)::String

    lines = String[];
    for (name, hash) ∈ hashes
        push!(lines, get(sizes, name, "-") * " " * hash * " " * folder_url * name);
    end
    for (name, size) ∈ sizes
        if (haskey(hashes, name) == false)
            push!(lines, size * " - " * folder_url * name);
        end
    end

    return join(lines, "\n");
end

# === A FILE LIST ABOVE HERE ================================================= #

# === A JSON-LINES TABLE BELOW HERE ========================================== #
"""
    _json_object(line::AbstractString) -> Union{Nothing,OrderedDict{String,Any}}

The JSON object that `line` holds, with its keys in the order of the line, or
`nothing` when `line` is not JSON or is JSON of another kind, e.g. a list.
"""
function _json_object(line::AbstractString)::Union{Nothing,OrderedDict{String,Any}}

    record = nothing;
    try
        record = JSON.parse(line; dicttype = OrderedDict{String,Any});
    catch
        return nothing;
    end

    if (isa(record, OrderedDict{String,Any}) == false)
        return nothing;
    end

    return record;
end

"""
    _narrowed_column(values::Vector{Any}) -> Vector

The values of one column of a JSON-lines table, in a vector of the narrowest
type that holds them. A column whose values are all text is `String`, and
likewise for `Int64`, `Float64`, and `Bool`. A column that holds whole numbers
and other numbers uses `Float64` when the conversion preserves every integer.
Otherwise each value keeps its original numeric type. The type is joined with `Missing` when a value
is `missing`. A column of nested values, of values of several kinds, or of
`missing` alone stays a `Vector{Any}`.
"""
function _narrowed_column(values::Vector{Any})::Vector

    # the types of the values that are not missing -
    kinds = Set{DataType}();
    has_missing = false;
    for value ∈ values
        if (ismissing(value) == true)
            has_missing = true;
        else
            push!(kinds, typeof(value));
        end
    end

    # one type, or whole numbers together with other numbers -
    kind = Any;
    if (length(kinds) == 1)
        kind = only(kinds);
    elseif (kinds == Set{DataType}([Int64, Float64]))
        for value ∈ values
            if (isa(value, Int64) == true && Float64(value) != value)
                return values;
            end
        end
        kind = Float64;
    end

    # a nested value, or values of several kinds: the column stays as it is -
    if (in(kind, [String, Int64, Float64, Bool]) == false)
        return values;
    end

    column = Vector{kind}();
    if (has_missing == true)
        column = Vector{Union{Missing,kind}}();
    end
    for value ∈ values
        push!(column, value);
    end

    return column;
end

"""
    _add_record!(keys_seen::Vector{String}, values::Dict{String,Vector{Any}}, record::AbstractDict,
        rows::Int) -> Nothing

Add `record`, a JSON object, as row number `rows` of a table that is built
column by column. The `values` dictionary holds the values of each key so far,
and the `keys_seen` vector holds the keys in the order first seen. A key that `record` is the first to
have becomes a new column, which is `missing` in every earlier row. A key that
`record` lacks, and a key whose value is `null`, is `missing` in this row.
"""
function _add_record!(keys_seen::Vector{String}, values::Dict{String,Vector{Any}}, record::AbstractDict,
    rows::Int)::Nothing

    for (key, value) ∈ record

        # a new key is a new column, which is missing in every row so far -
        if (haskey(values, key) == false)
            push!(keys_seen, key);
            values[key] = Vector{Any}(missing, rows - 1);
        end

        # GDELT writes null for a value that it does not have -
        if (isnothing(value) == true)
            push!(values[key], missing);
        else
            push!(values[key], value);
        end
    end

    # a key that this record lacks is missing in this row -
    for key ∈ keys_seen
        if (length(values[key]) < rows)
            push!(values[key], missing);
        end
    end

    return nothing;
end

"""
    _json_lines_table(text::String) -> DataFrame

The table of a JSON-lines GDELT file: one row per line of `text` that holds a
JSON object, and one column per key. The columns are in the order in which the
keys first appear in `text`. A row has `missing` in the column of a key that its
line lacks, and in the column of a key whose value is `null`. A nested value, a
list or an object, is kept as the JSON parser read it, and an object keeps the
order of its keys. The [`_narrowed_column`](@ref) function gives the type of
each column.

A blank line is not a row. A line that is not a JSON object is a damaged row. A
damaged row is left out of the table, and the number of damaged rows is stored
in the metadata of the table: read it with `metadata(table, "malformed_rows")`.
"""
function _json_lines_table(text::String)::DataFrame

    keys_seen = String[];                   # the keys, in the order first seen
    values = Dict{String,Vector{Any}}();    # the values of each key, one per row
    rows = 0;
    malformed_rows = 0;
    for line ∈ eachsplit(text, '\n')

        if (isempty(strip(line)) == true)
            continue;
        end

        # a line that is not a JSON object cannot be put under the columns -
        record = _json_object(line);
        if (isnothing(record) == true)
            malformed_rows += 1;
            continue;
        end
        rows += 1;
        _add_record!(keys_seen, values, record, rows);
    end

    table = DataFrame();
    for key ∈ keys_seen
        table[!, key] = _narrowed_column(values[key]);
    end
    metadata!(table, "malformed_rows", malformed_rows; style = :note);

    return table;
end

# === A JSON-LINES TABLE ABOVE HERE ========================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
