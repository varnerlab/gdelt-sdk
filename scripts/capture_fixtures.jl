# =============================================================================
# GdeltSDK | capture the fixtures of the tests
# =============================================================================
# The tests never call GDELT. They answer each request with a saved GDELT
# response from test/fixtures/. This script makes those saved responses: it
# requests each address in the CAPTURES table below from GDELT, once, and
# writes the response to test/fixtures/<name>.
#
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl
#   julia --project=. --startup-file=no scripts/capture_fixtures.jl doc_artlist.json doc_empty.json
#
# With no argument the script captures every fixture. With arguments it
# captures the fixtures named.
#
# GDELT asks for at most one request every 5 seconds on the host of its query
# APIs. On 2026-12-12 that host answered HTTP 429 to requests that were sent 20
# seconds apart, and to four requests in a row that were sent 70 seconds apart,
# after a burst of requests from the same machine. So this script is patient: it
# waits 90 seconds between two requests to that host, and 6 minutes after a 429.
# A run that captures every fixture of the query APIs takes about an hour.
# GDELT does not limit requests to its data host.
#
# When GDELT refuses a fixture three times, the script goes on to the next
# fixture, and names the fixtures that were not captured in its last line.
#
# The script does not load the package, so that the script runs when the package
# does not. It uses the Downloads standard library, and the JSON, ZipArchives,
# and CodecZlib packages in the project.
#
# A fixture of a query API is a real GDELT response, saved as GDELT sent it,
# byte for byte: each request asks for a small result. A GDELT file is too
# large to save whole, so a fixture of a file holds the first 5 rows of the
# file, packed the way GDELT packs the file, and a fixture of a long file list
# holds the first 10 and the last 10 lines of the list. A fixture of a lookup
# table holds the first 5 rows of the table. Two rows of the fixture
# v2_gkg.zip are damaged on purpose; see the `damaged_rows` function.
# =============================================================================
import CodecZlib
import Downloads
import JSON
import ZipArchives

const _PATH_TO_ROOT = dirname(dirname(@__FILE__));
const _PATH_TO_FIXTURES = joinpath(_PATH_TO_ROOT, "test", "fixtures");

const API_HOST = "https://api.gdeltproject.org";
const DATA_HOST = "https://data.gdeltproject.org";

const API_WAIT_SECONDS = 90.0;         # between two requests to the host of the query APIs
const RATE_LIMIT_WAIT_SECONDS = 360.0; # after an HTTP 429
const MAX_ATTEMPTS = 3;                # tries of one request
const USER_AGENT = "GdeltSDK.jl fixture capture";

const FIXTURE_ROWS = 5;    # the rows kept of a GDELT file
const FIXTURE_LINES = 10;  # the lines kept at each end of a long file list
const RANGE_BYTES = 4096;  # the bytes requested at each end of a long file list
const START_BYTES = 2097152; # the bytes requested from the start of a gzipped file or of a lookup table

# the addresses of the query APIs -
const DOC = API_HOST * "/api/v2/doc/doc";
const CONTEXT = API_HOST * "/api/v2/context/context";
const TV = API_HOST * "/api/v2/tv/tv";
const TVAI = API_HOST * "/api/v2/tvai/tvai";
const GEOJSON = API_HOST * "/api/v1/gkg_geojson";

# The television archive ends on 2024-10-10, so every television request asks
# for the week that starts on 2024-09-01.
const TV_WEEK = "&startdatetime=20240901000000&enddatetime=20240908000000";

# the fixtures: the name of the file, and the address to request -
const CAPTURES = [

    # DOC 2.0, the article list -
    (name = "doc_artlist.json", url = DOC * "?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_empty.json", url = DOC * "?query=zzzqqqxxxyyy&mode=artlist&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_error.txt", url = DOC * "?query=a&mode=artlist&format=json"), # GDELT refuses a query of one letter, in plain text

    # DOC 2.0, the image modes -
    (name = "doc_imagecollage.json", url = DOC * "?query=inflation&mode=imagecollage&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_imagecollageinfo.json", url = DOC * "?query=inflation&mode=imagecollageinfo&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_imagecollageshare.json", url = DOC * "?query=inflation&mode=imagecollageshare&format=json&timespan=1d&maxrecords=5"),

    # DOC 2.0, the timeline modes. A window of 2 weeks gives one time step per day -
    (name = "doc_timelinevol.json", url = DOC * "?query=inflation&mode=timelinevol&format=json&timespan=2w"),
    (name = "doc_timelinevolraw.json", url = DOC * "?query=inflation&mode=timelinevolraw&format=json&timespan=2w"),
    (name = "doc_timelinevolinfo.json", url = DOC * "?query=inflation&mode=timelinevolinfo&format=json&timespan=2w"),
    (name = "doc_timelinetone.json", url = DOC * "?query=inflation&mode=timelinetone&format=json&timespan=2w"),
    (name = "doc_timelinelang.json", url = DOC * "?query=inflation&mode=timelinelang&format=json&timespan=2w"),
    (name = "doc_timelinesourcecountry.json", url = DOC * "?query=inflation&mode=timelinesourcecountry&format=json&timespan=2w"),

    # DOC 2.0, the tone chart and the two word clouds of image tags -
    (name = "doc_tonechart.json", url = DOC * "?query=inflation&mode=tonechart&format=json&timespan=1d&maxrecords=5"),
    (name = "doc_wordcloudimagetags.json", url = DOC * "?query=inflation&mode=wordcloudimagetags&format=json&timespan=1w"),
    (name = "doc_wordcloudimagewebtags.json", url = DOC * "?query=inflation&mode=wordcloudimagewebtags&format=json&timespan=1w"),

    # Context 2.0 -
    (name = "context_artlist.json", url = CONTEXT * "?query=inflation&mode=artlist&maxrecords=3&format=json&timespan=1d"),

    # TV 2.0 -
    (name = "tv_clipgallery.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=clipgallery"),
    (name = "tv_showchart.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=showchart"),
    (name = "tv_stationchart.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=stationchart"),
    (name = "tv_stationdetails.json", url = TV * "?mode=stationdetails&format=json"),
    (name = "tv_timelinevol.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=timelinevol"),
    (name = "tv_timelinevolheatmap.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=timelinevolheatmap"),
    (name = "tv_timelinevolstream.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=timelinevolstream"),
    (name = "tv_timelinevolnorm.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=timelinevolnorm"),
    (name = "tv_trendingtopics.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=trendingtopics"),
    (name = "tv_wordcloud.json", url = TV * "?query=inflation+station%3ACNN&format=json" * TV_WEEK * "&maxrecords=5&mode=wordcloud"),

    # TV AI. The query looks for the word "inflation" in the text on the screen -
    (name = "tvai_clipgallery.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=clipgallery&format=json" * TV_WEEK * "&maxrecords=5"),
    (name = "tvai_timelinevol.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=timelinevol&format=json" * TV_WEEK),
    (name = "tvai_timelinevolheatmap.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=timelinevolheatmap&format=json" * TV_WEEK),
    (name = "tvai_timelinevolstream.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=timelinevolstream&format=json" * TV_WEEK),
    (name = "tvai_timelinevolnorm.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=timelinevolnorm&format=json" * TV_WEEK),
    (name = "tvai_showchart.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=showchart&format=json" * TV_WEEK),
    (name = "tvai_stationchart.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=stationchart&format=json" * TV_WEEK),
    (name = "tvai_stationdetails.json", url = TVAI * "?mode=stationdetails&format=json"),
    (name = "tvai_wordcloudasr.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=wordcloudasr&format=json" * TV_WEEK),
    (name = "tvai_wordcloudcap.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=wordcloudcap&format=json" * TV_WEEK),
    (name = "tvai_wordcloudcapnlp.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=wordcloudcapnlp&format=json" * TV_WEEK),
    (name = "tvai_wordcloudocr.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=wordcloudocr&format=json" * TV_WEEK),
    (name = "tvai_wordcloudvisual.json", url = TVAI * "?query=ocr%3A%22inflation%22+station%3ACNN&mode=wordcloudvisual&format=json" * TV_WEEK),
    (name = "tvai_capnlpentitydetails.json", url = TVAI * "?mode=capnlpentitydetails&format=json&maxrecords=5"),
    (name = "tvai_visualentitydetails.json", url = TVAI * "?mode=visualentitydetails&format=json&maxrecords=5"),

    # GKG GeoJSON 1.0, whose parameter names are upper case -
    (name = "gkg_geojson.json", url = GEOJSON * "?QUERY=ECON_INFLATION&TIMESPAN=1440&OUTPUTFIELDS=name,url"),
];

# The GDELT 2.0 files of one 15-minute batch. GDELT keeps every batch, so the
# stamp can stay as it is. On 2026-12-12 the latest-files list named GKG files
# that GDELT answered with HTTP 404 for at least 30 minutes, so this batch is
# an hour older than the newest batch of that moment.
const BATCH = DATA_HOST * "/gdeltv2/20261212141500";

# The folder of the datasets that are not part of GDELT 2.0, and the stamp of
# the files that GDELT writes each minute. GDELT keeps those files, so the stamp
# can stay as it is.
const V3 = DATA_HOST * "/gdeltv3";
const MINUTE = "20261212120100";

# The fixtures of the files: the name of the fixture, the address to request,
# and the part of the response that the fixture keeps:
#   :whole     the response as GDELT sent it
#   :ends      the first and the last FIXTURE_LINES lines of a long file list
#   :zip_rows  the first FIXTURE_ROWS rows of the one file in a zip, in a new zip
#   :zip_rows_damaged  the same, followed by the two rows of `damaged_rows`
#   :zip_header_rows   the header row and the first FIXTURE_ROWS rows of the one file in a zip
#   :gz_rows      the first FIXTURE_ROWS rows of a gzipped file, gzipped again
#   :rows         the first FIXTURE_ROWS rows of a text file
#   :header_rows  the header row and the first FIXTURE_ROWS rows of a text file
const FILE_CAPTURES = [

    # GDELT 2.0: the file lists, and the three files of one batch -
    (name = "lastupdate.txt", url = DATA_HOST * "/gdeltv2/lastupdate.txt", kind = :whole),
    (name = "lastupdate-translation.txt", url = DATA_HOST * "/gdeltv2/lastupdate-translation.txt", kind = :whole),
    (name = "masterfilelist.txt", url = DATA_HOST * "/gdeltv2/masterfilelist.txt", kind = :ends),
    (name = "v2_events.zip", url = BATCH * ".export.CSV.zip", kind = :zip_rows),
    (name = "v2_mentions.zip", url = BATCH * ".mentions.CSV.zip", kind = :zip_rows),
    (name = "v2_gkg.zip", url = BATCH * ".gkg.csv.zip", kind = :zip_rows_damaged),

    # GDELT 1.0: the two lists of each feed, a daily and a yearly events file,
    # and the two GKG files of one day, which start with a header row -
    (name = "v1_events_md5sums.txt", url = DATA_HOST * "/events/md5sums", kind = :ends),
    (name = "v1_events_filesizes.txt", url = DATA_HOST * "/events/filesizes", kind = :ends),
    (name = "v1_gkg_md5sums.txt", url = DATA_HOST * "/gkg/md5sums", kind = :ends),
    (name = "v1_gkg_filesizes.txt", url = DATA_HOST * "/gkg/filesizes", kind = :ends),
    (name = "v1_events.zip", url = DATA_HOST * "/events/20261211.export.CSV.zip", kind = :zip_rows),
    (name = "v1_events_1979.zip", url = DATA_HOST * "/events/1979.zip", kind = :zip_rows),
    (name = "v1_gkg.zip", url = DATA_HOST * "/gkg/20261211.gkg.csv.zip", kind = :zip_header_rows),
    (name = "v1_gkgcounts.zip", url = DATA_HOST * "/gkg/20261211.gkgcounts.csv.zip", kind = :zip_header_rows),

    # the graphs that GDELT writes each minute. On 2026-12-12 these files
    # answered for the stamp 20261212120100, and not for 20261212120000 -
    (name = "gqg.json.gz", url = V3 * "/gqg/" * MINUTE * ".gqg.json.gz", kind = :gz_rows),
    (name = "gemg.json.gz", url = V3 * "/gemg/" * MINUTE * ".gemg.json.gz", kind = :gz_rows),
    (name = "grg.json.gz", url = V3 * "/grg/" * MINUTE * ".grg.vcn.json.gz", kind = :gz_rows),
    (name = "gdg.json.gz", url = V3 * "/gdg/" * MINUTE * ".gdg.v3.json.gz", kind = :gz_rows),
    (name = "web_ngrams3.json.gz", url = V3 * "/webngrams/" * MINUTE * ".webngrams.json.gz", kind = :gz_rows),
    (name = "gal.json.gz", url = V3 * "/gal/" * MINUTE * ".gal.json.gz", kind = :gz_rows),

    # the Global Frontpage Graph. On 2026-12-12 its newest files held no rows,
    # so the fixture is a file of 2025 -
    (name = "gfg_lastupdate.txt", url = V3 * "/gfg/alpha/lastupdate.txt", kind = :whole),
    (name = "gfg.txt.gz", url = V3 * "/gfg/alpha/20250601120000.LINKS.TXT.gz", kind = :gz_rows),

    # the Global Geographic Graph, and the Global Entity Graph. On 2026-12-12
    # the Entity Graph had a file for each minute until 2026-06-18, and four
    # files after that day, each with one row -
    (name = "ggg_masterfilelist.txt", url = V3 * "/ggg/MASTERFILELIST.TXT", kind = :ends),
    (name = "ggg.json.gz", url = V3 * "/ggg/20261201.ggg.v1.english.json.gz", kind = :gz_rows),
    (name = "geg_masterfilelist.txt", url = V3 * "/geg_gcnlapi/MASTERFILELIST.TXT", kind = :ends),
    (name = "geg.json.gz", url = V3 * "/geg_gcnlapi/20260618222300.geg-gcnlapi.json.gz", kind = :gz_rows),

    # the Web NGrams of one 15-minute batch -
    (name = "web_ngrams_lastupdate.txt", url = V3 * "/web/ngrams/LASTUPDATE.TXT", kind = :whole),
    (name = "web_ngrams_masterfilelist.txt", url = V3 * "/web/ngrams/MASTERFILELIST.TXT", kind = :ends),
    (name = "web_ngrams_1gram.txt.gz", url = V3 * "/web/ngrams/20261212144500.1gram.txt.gz", kind = :gz_rows),
    (name = "web_chargrams.txt.gz", url = V3 * "/web/ngrams/20261212144500.chargram.txt.gz", kind = :gz_rows),

    # the ngrams of television and radio news. The files of CNN end on
    # 2024-10-10, and a file of the two per-show datasets is named for its show -
    (name = "tv_ngrams_filelist.txt", url = V3 * "/iatv/ngrams/FILELIST-CNN.TXT", kind = :ends),
    (name = "tv_ngrams_1gram.txt.gz", url = V3 * "/iatv/ngrams/20241010.CNN.1gram.txt.gz", kind = :gz_rows),
    (name = "tv_ngrams2_inventory.txt", url = V3 * "/iatv/ngramsv2/20200601.txt", kind = :ends),
    (name = "tv_ngrams2_1gram.txt.gz", url = V3 * "/iatv/ngramsv2/ALJAZ_20200601_000000_NEWS_LIVE_-_30.1gram.v2.txt.gz", kind = :gz_rows),
    (name = "radio_ngrams_inventory.txt", url = V3 * "/iaradio/ngrams/20200601.txt", kind = :ends),
    (name = "radio_ngrams_1gram.txt.gz", url = V3 * "/iaradio/ngrams/BBC_World_Service_20200601_000000.1gram.txt.gz", kind = :gz_rows),

    # the Visual Global Knowledge Graph, whose newest file is of 2022-02-22 -
    (name = "vgkg_lastupdate.txt", url = DATA_HOST * "/gdeltv2_cloudvision/lastupdate.txt", kind = :whole),
    (name = "vgkg_20160212213000.csv.gz", url = DATA_HOST * "/gdeltv2_cloudvision/20160212213000.imagetagsv1.csv.gz", kind = :gz_rows),
    (name = "vgkg.csv.gz", url = DATA_HOST * "/gdeltv2_cloudvision/20220222160000.imagetags.csv.gz", kind = :gz_rows),

    # the lookup tables. The GCAM codebook starts with a header row -
    (name = "lookup_gkgthemes.txt", url = DATA_HOST * "/api/v2/guides/LOOKUP-GKGTHEMES.TXT", kind = :rows),
    (name = "lookup_countries.txt", url = DATA_HOST * "/api/v2/guides/LOOKUP-COUNTRIES.TXT", kind = :rows),
    (name = "lookup_languages.txt", url = DATA_HOST * "/api/v2/guides/LOOKUP-LANGUAGES.TXT", kind = :rows),
    (name = "lookup_imagetags.txt", url = DATA_HOST * "/api/v2/guides/LOOKUP-IMAGETAGS.TXT", kind = :rows),
    (name = "lookup_imagewebtags.txt", url = DATA_HOST * "/api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT", kind = :rows),
    (name = "lookup_gcam.txt", url = DATA_HOST * "/documentation/GCAM-MASTER-CODEBOOK.TXT", kind = :header_rows),
];

"""
    request(address::String, range::String = "") -> Tuple{Int,Vector{UInt8}}

Send an HTTP GET to `address`, and return the HTTP status and the response
body. A status that is not `200` is returned, not thrown, so that the caller
decides what a `429` means. A `range` such as `"bytes=0-4095"` asks for a part
of the body, which GDELT answers with the status `206`.
"""
function request(address::String, range::String = "")::Tuple{Int,Vector{UInt8}}

    headers = ["User-Agent" => USER_AGENT];
    if (isempty(range) == false)
        push!(headers, "Range" => range);
    end

    buffer = IOBuffer();
    response = Downloads.request(address; output = buffer, throw = false,
        headers = headers, timeout = 120);

    # no response came back -
    if (isa(response, Downloads.RequestError) == true)
        error("no response from $(address): $(response.message)");
    end

    return (Int(response.status), take!(buffer));
end

"""
    fetch_whole(name::String, address::String) -> Vector{UInt8}

Request `address` from GDELT and return the response body. A request that
GDELT answers with HTTP `429` is sent again after `RATE_LIMIT_WAIT_SECONDS`.
The `name` of the fixture is for the messages.
"""
function fetch_whole(name::String, address::String)::Vector{UInt8}

    is_api_request = startswith(address, API_HOST);

    status = 0;
    body = UInt8[];
    for attempt ∈ 1:MAX_ATTEMPTS

        status, body = request(address);

        # pace the requests to the host of the query APIs -
        if (is_api_request == true)
            sleep(API_WAIT_SECONDS);
        end

        # anything but a 429 is the answer -
        if (status != 429)
            break;
        end
        println("  429 from GDELT, waiting $(RATE_LIMIT_WAIT_SECONDS) seconds (attempt $(attempt) of $(MAX_ATTEMPTS))");
        sleep(RATE_LIMIT_WAIT_SECONDS);
    end

    if (status != 200)
        error("GDELT answered HTTP $(status) for $(name): $(first(String(copy(body)), 200))");
    end

    return body;
end

"""
    first_lines(bytes::Vector{UInt8}, count::Int) -> Vector{UInt8}

The first `count` lines of `bytes`, each with the newline that ends it, or all
of `bytes` when it holds fewer lines.
"""
function first_lines(bytes::Vector{UInt8}, count::Int)::Vector{UInt8}

    seen = 0;
    for (index, byte) ∈ enumerate(bytes)
        if (byte == UInt8('\n'))
            seen += 1;
            if (seen == count)
                return bytes[1:index];
            end
        end
    end

    return bytes;
end

"""
    fetch_ends(name::String, address::String) -> Vector{UInt8}

The first and the last `FIXTURE_LINES` lines of the file list at `address`,
read with two HTTP `Range` requests, so that a list of 130 MB is not downloaded.
"""
function fetch_ends(name::String, address::String)::Vector{UInt8}

    status, head = request(address, "bytes=0-$(RANGE_BYTES - 1)");
    if (status != 206)
        error("GDELT answered HTTP $(status) for the start of $(name)");
    end

    status, tail = request(address, "bytes=-$(RANGE_BYTES)");
    if (status != 206)
        error("GDELT answered HTTP $(status) for the end of $(name)");
    end

    # the tail starts in the middle of a line: drop that line, and keep the last lines -
    lines = split(String(tail), '\n'; keepempty = false)[2:end];
    last_lines = lines[max(1, length(lines) - FIXTURE_LINES + 1):end];

    return vcat(first_lines(head, FIXTURE_LINES), Vector{UInt8}(join(last_lines, "\n") * "\n"));
end

"""
    fetch_start(name::String, address::String) -> Vector{UInt8}

The first `START_BYTES` bytes of the file at `address`, read with one HTTP
`Range` request, so that a file of 30 MB is not downloaded for its first rows.
GDELT answers with the whole file when the file is smaller.
"""
function fetch_start(name::String, address::String)::Vector{UInt8}

    status, body = request(address, "bytes=0-$(START_BYTES - 1)");
    if (status != 206 && status != 200)
        error("GDELT answered HTTP $(status) for the start of $(name)");
    end

    return body;
end

"""
    gz_rows(part::Vector{UInt8}, count::Int) -> Vector{UInt8}

The first `count` lines of a gzipped file, gzipped again. The `part` is the
start of the gzipped file: the lines are unpacked one at a time, so the rest of
the file is not needed.
"""
function gz_rows(part::Vector{UInt8}, count::Int)::Vector{UInt8}

    stream = CodecZlib.GzipDecompressorStream(IOBuffer(part));
    rows = IOBuffer();
    for _ ∈ 1:count
        if (eof(stream) == true)
            break;
        end
        write(rows, readline(stream; keep = true));
    end
    close(stream);

    return transcode(CodecZlib.GzipCompressor, take!(rows));
end

"""
    damaged_rows(row::Vector{UInt8}) -> Vector{UInt8}

Two damaged copies of `row`, a tab-delimited row of a GKG file that ends with a
newline. The first copy lacks the last column of `row`. The second copy has the
bytes `0xff 0xfe`, which are not valid UTF-8, at the start of its fifth column,
the address of the article.

These two rows are the only rows in any fixture that GDELT did not write. The
tests use the two rows to check what the package does with a damaged file.
"""
function damaged_rows(row::Vector{UInt8})::Vector{UInt8}

    tab = UInt8('\t');

    # the first copy: everything before the last tab, and a newline -
    last_tab = findlast(isequal(tab), row);
    short_row = vcat(row[1:(last_tab - 1)], UInt8('\n'));

    # the second copy: two bad bytes after the fourth tab -
    tabs = findall(isequal(tab), row);
    fourth_tab = tabs[4];
    bad_row = vcat(row[1:fourth_tab], UInt8[0xff, 0xfe], row[(fourth_tab + 1):end]);

    return vcat(short_row, bad_row);
end

"""
    zip_rows(body::Vector{UInt8}, count::Int, damaged::Bool) -> Vector{UInt8}

A zip that holds the first `count` lines of the one file in the zip `body`,
under the name that the file has in `body`. When `damaged` is `true`, the two
rows of `damaged_rows` follow those lines.
"""
function zip_rows(body::Vector{UInt8}, count::Int, damaged::Bool)::Vector{UInt8}

    # read the one file of GDELT's zip -
    reader = ZipArchives.ZipReader(body);
    entry_name = only(ZipArchives.zip_names(reader));
    rows = first_lines(ZipArchives.zip_readentry(reader, entry_name), count);

    if (damaged == true)
        rows = vcat(rows, damaged_rows(first_lines(rows, 1)));
    end

    # pack the rows the way GDELT packs the file -
    buffer = IOBuffer();
    writer = ZipArchives.ZipWriter(buffer);
    ZipArchives.zip_newfile(writer, entry_name; compress = true);
    write(writer, rows);
    close(writer);

    return take!(buffer);
end

"""
    _check_query_capture(name::String, content::Vector{UInt8}) -> Nothing

Check a query response before replacing a saved fixture. An empty JSON object
is a valid search result. The short-query fixture holds GDELT's error in plain text.
"""
function _check_query_capture(name::String, content::Vector{UInt8})::Nothing

    if (name == "doc_error.txt")
        if (strip(String(copy(content))) != "Your query was too short or too long.")
            throw(ArgumentError("$(name) did not contain GDELT's short-query error."));
        end
    elseif (endswith(name, ".json") == true)
        body = String(copy(content));
        if (isvalid(body) == false)
            throw(ArgumentError("$(name) contained invalid UTF-8."));
        end
        payload = try
            JSON.parse(body);
        catch exception
            if (isa(exception, InterruptException) == true)
                rethrow();
            end
            throw(ArgumentError("$(name) did not contain a JSON response."));
        end
        if (isa(payload, AbstractDict) == false || haskey(payload, "error") == true)
            throw(ArgumentError("$(name) did not contain a query result."));
        end
        if (isempty(payload) == false)
            for entry ∈ values(payload)
                if (isa(entry, AbstractVector) == true)
                    return nothing;
                end
            end
            throw(ArgumentError("$(name) contained no list of results."));
        end
    end

    return nothing;
end

"""
    capture(name::String, address::String, kind::Symbol; directory::String = _PATH_TO_FIXTURES) -> String

Request `address` from GDELT, keep the part of the response that `kind` names,
and save the fixture as `name` in `directory`, which defaults to `test/fixtures/`.
The comments on the `FILE_CAPTURES` table describe each kind of fixture.

### Returns
- `String`: the path of the file that was written.
"""
function capture(name::String, address::String, kind::Symbol; directory::String = _PATH_TO_FIXTURES)::String

    content = UInt8[];
    if (kind == :whole)
        content = fetch_whole(name, address);
    elseif (kind == :ends)
        content = fetch_ends(name, address);
    elseif (kind == :zip_rows)
        content = zip_rows(fetch_whole(name, address), FIXTURE_ROWS, false);
    elseif (kind == :zip_rows_damaged)
        content = zip_rows(fetch_whole(name, address), FIXTURE_ROWS, true);
    elseif (kind == :zip_header_rows)
        content = zip_rows(fetch_whole(name, address), FIXTURE_ROWS + 1, false);
    elseif (kind == :gz_rows)
        content = gz_rows(fetch_start(name, address), FIXTURE_ROWS);
    elseif (kind == :rows)
        content = first_lines(fetch_start(name, address), FIXTURE_ROWS);
    elseif (kind == :header_rows)
        content = first_lines(fetch_start(name, address), FIXTURE_ROWS + 1);
    else
        error("$(kind) is not a kind of fixture");
    end

    _check_query_capture(name, content);
    mkpath(directory);
    path = joinpath(directory, name);
    write(path, content);

    return path;
end

"""
    main(arguments::Vector{String}) -> Nothing

Capture the fixtures named in `arguments`, or every fixture of the `CAPTURES`
and `FILE_CAPTURES` tables when `arguments` is empty, and print one line for
each. When GDELT refuses a fixture, the script goes on to the next fixture,
prints the names of the fixtures that were not captured as its last line, and
ends with the exit status `1`.
"""
function main(arguments::Vector{String})::Nothing

    # every fixture, with its kind: a response of a query API is saved whole -
    rows = copy(FILE_CAPTURES);
    for row ∈ CAPTURES
        push!(rows, (name = row.name, url = row.url, kind = :whole));
    end

    # an argument that is not the name of a fixture is a mistake -
    names = [row.name for row ∈ rows];
    for argument ∈ arguments
        if (in(argument, names) == false)
            error("$(argument) is not a fixture. The fixtures are: $(join(names, ", "))");
        end
    end

    failed = String[];
    for row ∈ rows

        # skip a fixture that was not asked for -
        if (isempty(arguments) == false && in(row.name, arguments) == false)
            continue;
        end

        # one fixture that GDELT refuses does not stop the others -
        try
            path = capture(row.name, row.url, row.kind);
            println("$(row.name): $(filesize(path)) bytes");
        catch exception
            push!(failed, row.name);
            println("$(row.name): FAILED, $(sprint(showerror, exception))");
        end
        flush(stdout);
    end

    # say which fixtures to capture again, and end with an error status -
    if (isempty(failed) == false)
        println("Not captured: $(join(failed, " "))");
        exit(1);
    end

    return nothing;
end

# run the captures when this file is run as a script, and not when it is included -
if (abspath(PROGRAM_FILE) == @__FILE__)
    main(ARGS);
end
