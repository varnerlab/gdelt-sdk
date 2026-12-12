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

# the two forms of the time that starts the name of a GDELT file -
const _GDELT_STAMP_FORMAT = dateformat"yyyymmddHHMMSS";
const _GDELT_DATE_FORMAT = dateformat"yyyymmdd";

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
    names = zip_names(reader);
    if (length(names) != 1)
        throw(ArgumentError("a GDELT zip holds one file, and this zip holds $(length(names))."));
    end

    return zip_readentry(reader, names[1]);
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

The time that starts the name of a GDELT file, in UTC: 14 digits,
`yyyymmddHHMMSS`, or 8 digits, `yyyymmdd`, for a file that covers a day. The
function returns `nothing` for a name that starts with neither.
"""
function _file_time(name::AbstractString)::Union{Nothing,DateTime}

    # the digits that start the name -
    found = match(r"^[0-9]+", name);
    if (isnothing(found) == true)
        return nothing;
    end
    digits = found.match;

    if (length(digits) == 14)
        return tryparse(DateTime, digits, _GDELT_STAMP_FORMAT);
    end

    if (length(digits) == 8)
        return tryparse(DateTime, digits, _GDELT_DATE_FORMAT);
    end

    return nothing;
end

"""
    _file_list_entry(line::AbstractString)

One line of a GDELT file list, as the named tuple
`(time, url, name, size, md5)`, or `nothing` for a line that does not name a
file. A line is `<size> <md5> <url>`, or `<url>` alone, and then the `size` and
the `md5` are `missing`.
"""
function _file_list_entry(line::AbstractString)

    parts = split(strip(line), ' '; keepempty = false);

    size = missing;
    md5 = missing;
    address = "";
    if (length(parts) == 3)
        size = tryparse(Int64, parts[1]);
        if (isnothing(size) == true)
            return nothing;
        end
        md5 = String(parts[2]);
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

A line that does not name a file is skipped.
"""
function _file_list_table(text::String)::DataFrame

    table = DataFrame(time = DateTime[], url = String[], name = String[],
        size = Union{Missing,Int64}[], md5 = Union{Missing,String}[]);

    for line ∈ eachsplit(text, '\n')
        entry = _file_list_entry(line);
        if (isnothing(entry) == false)
            push!(table, entry);
        end
    end

    return table;
end

# === A FILE LIST ABOVE HERE ================================================= #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #
