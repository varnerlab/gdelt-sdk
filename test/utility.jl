# =============================================================================
# Tests of src/Utility.jl: the functions that turn the bytes of a GDELT file
# into a table. These tests need no server and no fixture.
# =============================================================================
using Test
using GdeltSDK
using DataFrames
using Dates
import CodecZlib
import ZipArchives

"""
    zip_of(entries::Vector{Pair{String,String}}) -> Vector{UInt8}

The bytes of a zip file that holds `entries`, each a name and its text.
"""
function zip_of(entries::Vector{Pair{String,String}})::Vector{UInt8}

    buffer = IOBuffer();
    writer = ZipArchives.ZipWriter(buffer);
    for (name, text) ∈ entries
        ZipArchives.zip_newfile(writer, name; compress = true);
        write(writer, text);
    end
    close(writer);

    return take!(buffer);
end

@testset "a zip with one entry, and a gzip file" begin

    @test GdeltSDK._unzip_single(zip_of(["a.csv" => "1\t2\n"])) == Vector{UInt8}("1\t2\n")

    # GDELT's zips hold one file. Another number of entries is not a GDELT file -
    @test_throws ArgumentError GdeltSDK._unzip_single(zip_of(["a.csv" => "1", "b.csv" => "2"]))
    @test_throws ArgumentError GdeltSDK._unzip_single(zip_of(Pair{String,String}[]))

    packed = transcode(CodecZlib.GzipCompressor, Vector{UInt8}("{\"a\": 1}\n"));
    @test GdeltSDK._gunzip(packed) == Vector{UInt8}("{\"a\": 1}\n")
end

@testset "bytes that are not valid UTF-8 are replaced" begin

    @test GdeltSDK._valid_text(Vector{UInt8}("café")) == "café"
    @test GdeltSDK._valid_text(UInt8[0x61, 0xff, 0xfe, 0x62]) == "a��b"
    @test isvalid(GdeltSDK._valid_text(UInt8[0xe2, 0x82]))      # a character cut short
    @test GdeltSDK._valid_text(UInt8[]) == ""
end

@testset "a tab-delimited table" begin

    columns = ["id", "name", "score"];
    text = "1\tone\t0.5\r\n2\ttwo\t\n\n3\tthree\n4\tfour\t1.5\textra\n5\tfive\t2.5";
    table = GdeltSDK._tabbed_table(text, columns);

    # rows 3 and 4 do not have three fields, and the blank line is not a row -
    @test names(table) == columns
    @test table.id == ["1", "2", "5"]
    @test table.score == ["0.5", "", "2.5"]                     # the \r is gone, and an empty field stays
    @test metadata(table, "malformed_rows") == 2

    # no text gives no rows, and the same columns -
    empty_table = GdeltSDK._tabbed_table("", columns);
    @test nrow(empty_table) == 0
    @test names(empty_table) == columns
    @test metadata(empty_table, "malformed_rows") == 0

    # numbers: an empty field is missing -
    GdeltSDK._parse_columns!(table, Dict{String,DataType}("id" => Int64, "score" => Float64));
    @test eltype(table.id) == Union{Missing,Int64}
    @test eltype(table.score) == Union{Missing,Float64}
    @test table.id == [1, 2, 5]
    @test ismissing(table.score[2]) == true
    @test table.score[3] == 2.5
    @test eltype(table.name) == String                          # a column that was not named stays text
    @test metadata(table, "malformed_rows") == 2                # the count survives the parsing

    # a field that is not a number is missing, not an error: one bad field does not lose a file -
    odd = GdeltSDK._tabbed_table("x\ty\tz\n", columns);
    GdeltSDK._parse_columns!(odd, Dict{String,DataType}("id" => Int64));
    @test ismissing(odd.id[1]) == true
end

@testset "a file list" begin

    text = """
    49580 6efc91381670cf515889f7e12b5ea604 http://data.gdeltproject.org/gdeltv2/20261212143000.export.CSV.zip
    http://data.gdeltproject.org/gdeltv3/ggg/20261211.ggg.v1.english.json.gz

    this line is not a file
    2978138 ac59c18db5b6241d3e1daf3937d9881f http://data.gdeltproject.org/gdeltv2/20261212143000.gkg.csv.zip
    """;
    table = GdeltSDK._file_list_table(text);

    @test names(table) == ["time", "url", "name", "size", "md5"]
    @test nrow(table) == 3
    @test eltype(table.time) == DateTime
    @test table.time == [DateTime(2026, 12, 12, 14, 30), DateTime(2026, 12, 11), DateTime(2026, 12, 12, 14, 30)]
    @test table.name[1] == "20261212143000.export.CSV.zip"
    @test table.name[2] == "20261211.ggg.v1.english.json.gz"
    @test table.url[3] == "http://data.gdeltproject.org/gdeltv2/20261212143000.gkg.csv.zip"
    @test table.size[1] == 49580
    @test ismissing(table.size[2]) == true
    @test table.md5[3] == "ac59c18db5b6241d3e1daf3937d9881f"
    @test ismissing(table.md5[2]) == true

    # no lines, and the same columns -
    empty_table = GdeltSDK._file_list_table("");
    @test nrow(empty_table) == 0
    @test names(empty_table) == ["time", "url", "name", "size", "md5"]
    @test eltype(empty_table.size) == Union{Missing,Int64}
end
