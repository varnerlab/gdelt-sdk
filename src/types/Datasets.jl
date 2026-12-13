# =============================================================================
# GdeltSDK | the models of the other datasets and of the lookup tables
# =============================================================================
# GDELT publishes more datasets on data.gdeltproject.org than the GDELT 2.0 and
# GDELT 1.0 feeds of src/types/Files.jl. This file holds one model for each
# file list and each kind of file of those datasets, and one model for each of
# the six lookup tables.
#
# A file of these datasets is gzipped, and is in one of two formats:
#
#   JSON lines     one JSON object per line. The table has one row per line
#                  and one column per key, so the keys of the file are the
#                  names of the columns.
#   tab-delimited  no header row. The constants at the top of this file give
#                  the names of the columns, as GDELT's announcement of each
#                  dataset on blog.gdeltproject.org gives them.
#
# Two datasets that GDELT's data page names are not here, because their files
# answered HTTP 404 on 2026-12-12: the Visual Global Entity Graph 2.0 and the
# television advertising inventory files.
# =============================================================================

# === THE COLUMNS OF THE TAB-DELIMITED FILES BELOW HERE ====================== #
"""
    GDELT_FRONTPAGE_GRAPH_COLUMNS

The names of the 6 columns of a file of the Global Frontpage Graph, in the
order of the file. A row is one link on the front page of a news site.

The names and the fields are from GDELT's announcement of the dataset,
`blog.gdeltproject.org/announcing-gdelt-global-frontpage-graph-gfg/`:
- `DATE`: the hour of the scan, as the number `yyyymmddHHMMSS`.
- `FromFrontPageURL`: the address of the front page.
- `LinkID`: the place of the link on the front page, counted from `0` at the top.
- `LinkPercentMaxID`: the `LinkID` as a percentage of the largest `LinkID` of the front page, so that `0` is the top of the page and `100` is the bottom.
- `ToLinkURL`: the address that the link points to.
- `LinkText`: the text of the link.
"""
const GDELT_FRONTPAGE_GRAPH_COLUMNS = [
    "DATE", "FromFrontPageURL", "LinkID", "LinkPercentMaxID", "ToLinkURL", "LinkText",
];

"""
    GDELT_WEB_NGRAM_COLUMNS

The names of the 4 columns of a word file or a two-word file of the Web News
NGrams dataset, in the order of the file.

The names and the fields are from GDELT's announcement of the dataset,
`blog.gdeltproject.org/announcing-the-web-news-ngram-datasets-web-ngram/`:
- `DATE`: the quarter hour of the file, as the number `yyyymmddHHMMSS`.
- `LANG`: the name of the language of the articles, e.g. `ALBANIAN`.
- `NGRAM`: the word, or the two-word phrase.
- `COUNT`: the number of times that the word appears in the articles of that language in the quarter hour.
"""
const GDELT_WEB_NGRAM_COLUMNS = ["DATE", "LANG", "NGRAM", "COUNT"];

"""
    GDELT_WEB_CHARGRAM_COLUMNS

The names of the 5 columns of a character file of the Web News NGrams dataset,
in the order of the file.

The names and the fields are from GDELT's announcement of the character files,
`blog.gdeltproject.org/announcing-the-web-ngram-character-ngram-datasets/`:
- `DATE`: the quarter hour of the file, as the number `yyyymmddHHMMSS`.
- `LANG`: the name of the language of the articles, e.g. `Chinese`.
- `CHARLEN`: the number of characters in the sequence, from `1` to `5`.
- `NGRAM`: the sequence of characters.
- `COUNT`: the number of times that the sequence appears in the articles of that language in the quarter hour.
"""
const GDELT_WEB_CHARGRAM_COLUMNS = ["DATE", "LANG", "CHARLEN", "NGRAM", "COUNT"];

"""
    GDELT_TV_NGRAM_COLUMNS

The names of the 5 columns of a file of the Television News NGrams dataset, in
the order of the file.

The names are from GDELT's announcement of the dataset,
`blog.gdeltproject.org/announcing-the-television-news-ngram-datasets-tv-ngram/`:
- `DATE`: the day of the file, as the number `yyyymmdd`.
- `STATION`: the identifier of the station, e.g. `CNN`.
- `HOUR`: the start of the half hour of airtime, as the four digits `HHMM` in UTC, e.g. `1930`. The column is text, so that `0000` keeps its zeros.
- `WORD`: the word, or the two-word phrase.
- `COUNT`: the number of times that the word appears in the closed captions of the station in the half hour.
"""
const GDELT_TV_NGRAM_COLUMNS = ["DATE", "STATION", "HOUR", "WORD", "COUNT"];

"""
    GDELT_TV_NGRAM2_COLUMNS

The names of the 6 columns of a file of the Television News NGrams 2.0
dataset, in the order of the file.

The names are from GDELT's announcement of the dataset,
`blog.gdeltproject.org/announcing-the-television-news-ngram-2-0-dataset/`:
- `DATE`: the day that the show started, as the number `yyyymmdd`.
- `STATION`: the identifier of the station, e.g. `ALJAZ`.
- `HOUR`: the start of the 10 minutes of airtime, as the four digits `HHMM` in UTC, e.g. `0010`. The column is text, so that `0010` keeps its zeros.
- `WORD`: the phrase, of one to five words.
- `COUNT`: the number of times that the phrase appears in the closed captions of the show in the 10 minutes.
- `SHOW`: the name of the show.
"""
const GDELT_TV_NGRAM2_COLUMNS = ["DATE", "STATION", "HOUR", "WORD", "COUNT", "SHOW"];

"""
    GDELT_RADIO_NGRAM_COLUMNS

The names of the 6 columns of a file of the Radio News NGrams dataset, in the
order of the file.

The names are from GDELT's announcement of the dataset,
`blog.gdeltproject.org/announcing-the-radio-news-ngram-dataset/`:
- `DATE`: the day that the show started, as the number `yyyymmdd`.
- `STATION`: the name of the station, e.g. `BBC World Service`.
- `HOUR`: the start of the 10 minutes of airtime, as the four digits `HHMM` in UTC, e.g. `0010`. The column is text, so that `0010` keeps its zeros.
- `NGRAM`: the phrase, of one to five words.
- `COUNT`: the number of times that the phrase appears in the machine transcript of the show in the 10 minutes.
- `SHOW`: the name of the show, which is empty in the files of some stations.
"""
const GDELT_RADIO_NGRAM_COLUMNS = ["DATE", "STATION", "HOUR", "NGRAM", "COUNT", "SHOW"];

"""
    GDELT_VISUAL_GKG_COLUMNS

The names of the 12 columns of a file of the Visual Global Knowledge Graph
(VGKG), in the order of the file. A row is one image of an article, with what
Google's Cloud Vision API found in the image.

The first 9 fields are described in "The GDELT Visual Global Knowledge Graph
(VGKG) Data Format Codebook V1.0 ALPHA"
(`documentation/GDELT-Visual_Global_Knowledge_Graph-V1.0Alpha.pdf` on
`data.gdeltproject.org`). GDELT's announcement of the dataset,
`blog.gdeltproject.org/gdelt-visual-knowledge-graph-vgkg-v1-0-available/`, says
that GDELT added `LangHints` and `RawJSON` on the evening of 2016-02-12. A file
from before that evening has the first 9 columns only. The 11-column layout
places `RawJSON` directly after `LangHints`, without a `WidthHeight` field.

The names are spelled as in GDELT's table of the dataset in Google BigQuery,
`gdelt-bq.gdeltv2.cloudvision`. The codebook writes the first 9 names in upper
case, e.g. `DOCUMENTIDENTIFIER`.

- `DATE`: the time that GDELT saw the article, as the number `yyyymmddHHMMSS`.
- `DocumentIdentifier`: the address of the article.
- `ImageURL`: the address of the image.
- `Labels`: the labels of the image. The entries are divided by `<RECORD>`, and the fields of an entry by `<FIELD>`: the label, its score, and its identifier.
- `GeoLandmarks`: the landmarks that the image shows, in the same form.
- `Logos`: the logos that the image shows, in the same form.
- `SafeSearch`: the four scores of Google SafeSearch, divided by `<FIELD>`.
- `Faces`: the face detections, separated by `<RECORD>`. The `<FIELD>` separator divides each detection into measurements and polygons. A polygon lists pixel coordinates as `x,y` pairs separated by semicolons.
- `OCR`: the text in the image, with the blocks of text divided by `<RECORD>`.
- `LangHints`: the languages of the text in the image.
- `WidthHeight`: the width and the height of the image in pixels, divided by a comma.
- `RawJSON`: the response of the Cloud Vision API, as JSON text.
"""
const GDELT_VISUAL_GKG_COLUMNS = [
    "DATE", "DocumentIdentifier", "ImageURL", "Labels", "GeoLandmarks", "Logos",
    "SafeSearch", "Faces", "OCR", "LangHints", "WidthHeight", "RawJSON",
];

"""
    GDELT_GCAM_COLUMNS

The names of the 8 columns of the codebook of the Global Content Analysis
Measures (GCAM), as the header row of the codebook gives them. A row is one
dimension of one dictionary, e.g. the dimension `AESTHETIC` of the dictionary
`Forest Values`.

- `Variable`: the name of the dimension in the `GCAM` column of a GKG file, e.g. `c1.1`.
- `DictionaryID`, `DimensionID`: the number of the dictionary, and the number of the dimension in the dictionary.
- `Type`: `WORDCOUNT` for a dimension that counts words, or `SCOREDVALUE` for a dimension that gives a score.
- `LanguageCode`: the three-letter code of the language of the dictionary.
- `DictionaryHumanName`, `DimensionHumanName`: the names of the dictionary and of the dimension.
- `DictionaryCitation`: the publication that describes the dictionary.
"""
const GDELT_GCAM_COLUMNS = [
    "Variable", "DictionaryID", "DimensionID", "Type", "LanguageCode",
    "DictionaryHumanName", "DimensionHumanName", "DictionaryCitation",
];

# === THE COLUMNS OF THE TAB-DELIMITED FILES ABOVE HERE ====================== #

# === THE GRAPHS THAT GDELT WRITES EACH MINUTE BELOW HERE =================== #
"""
    mutable struct MyGdeltQuotationGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Quotation Graph (GQG), `GET /gdeltv3/gqg/<stamp>.gqg.json.gz`.
This endpoint returns the articles of one minute that hold a quotation, one row per
article, in every language that GDELT monitors. GDELT has published the files
since January 2020.

The table has one column per key of the file: `date`, `url`, `title`, `lang`, and
`quotes`. A value of `quotes` is a list with one entry per quotation, which holds
the quotation, `quote`, and the text before and after the quotation, `pre` and `post`.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltQuotationGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltQuotationGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltQuotationGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltQuotationGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltEmbeddedMetadataGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Embedded Metadata Graph (GEMG), `GET /gdeltv3/gemg/<stamp>.gemg.json.gz`.
This endpoint returns the metadata that the pages of the articles of one minute carry
in their HTML, one row per article. GDELT has published the files since July 2018.

The table has one column per key of the file: `date`, `url`, `title`, `lang`,
`jsonld`, and `metatags`. A value of `jsonld` is a list of the JSON-LD blocks of
the page, each as text. A value of `metatags` is a list of the meta tags of the
page, each with the keys `type`, `key`, and `value`.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltEmbeddedMetadataGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltEmbeddedMetadataGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltEmbeddedMetadataGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltEmbeddedMetadataGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltRelationshipGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Relationship Graph (GRG), `GET /gdeltv3/grg/<stamp>.grg.vcn.json.gz`.
This endpoint returns the verb phrases in the English articles of one minute, one row
per verb phrase with the words around it. GDELT has published the files since
October 2020.

The table has one column per key of the file: `date`, `pre`, `verb`, `post`, and
`urls`. The `verb` is the verb phrase, and `pre` and `post` are up to 6 words
before and after the verb phrase. A value of `urls` is a list of the articles
that hold the phrase, each with the keys `url` and `title`.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltRelationshipGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltRelationshipGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltRelationshipGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltRelationshipGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltDifferenceGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Difference Graph (GDG), `GET /gdeltv3/gdg/<stamp>.gdg.v3.json.gz`.
This endpoint returns what changed in the articles that GDELT fetched again in one
minute, one row per article. GDELT fetches each article again 24 hours and one
week after it first saw the article.

The table has one column per key of the file. Every row has the keys
`fetchdate_orig`, `fetchdate_check`, `status`, `page_url`, `page_title`,
`page_lang`, `page_domain_root`, and `page_domain_full`. The other keys depend on
the `status` of the row, e.g. `http_code` and `redirect_url` for the status
`HTTP_REDIRECT`, and a row of another status has `missing` in those columns.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltDifferenceGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltDifferenceGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltDifferenceGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltDifferenceGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltWebNGrams3FileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Web News NGrams 3.0 dataset, `GET /gdeltv3/webngrams/<stamp>.webngrams.json.gz`.
This endpoint returns each word of the articles of one minute with the words around
it, one row per place where a word appears. For a language that is written
without spaces between words, e.g. Chinese, a row is a character. GDELT has
published the files since January 2020.

The table has one column per key of the file: `date`, `ngram`, `lang`, `type`,
`pos`, `pre`, `post`, and `url`. The `type` is `1` for a word and `2` for a
character. The `pos` is the tenth of the article that holds the word, from `0`
for the first tenth to `90` for the last. The `pre` and the `post` are the text
before and after the word.

A file is large: the file of `20261212120100` is 29 MB and holds 1.1 million
rows. Save a file with the [`download`](@ref) method to read it in parts.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltWebNGrams3FileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltWebNGrams3FileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltWebNGrams3FileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltWebNGrams3FileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltArticleListFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the GDELT Article List (GAL), `GET /gdeltv3/gal/<stamp>.gal.json.gz`.
This endpoint returns the articles that GDELT saw in one minute, one row per article.

The table has one column per key of the file: `date`, `url`, `domain`,
`outletName`, `outletLogo`, `outletTwitter`, `title`, `image`, `desc`, `lang`, and
`author`.

GDELT does not write a file for every minute. A stamp with no file gives a
[`GdeltError`](@ref) with the status `404`.

### Fields
- `stamp::String`: the minute of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212120100"`.

### Constructors
- `MyGdeltArticleListFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltArticleListFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltArticleListFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltArticleListFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GRAPHS THAT GDELT WRITES EACH MINUTE ABOVE HERE =================== #

# === THE GLOBAL FRONTPAGE GRAPH BELOW HERE ================================= #
"""
    mutable struct MyGdeltFrontpageGraphLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the latest file of the Global Frontpage Graph (GFG), `GET /gdeltv3/gfg/alpha/lastupdate.txt`.
This endpoint returns the newest GFG file, with its size and its MD5 hash. GDELT
writes a GFG file every hour.

### Fields
The model has no fields.

### Constructors
- `MyGdeltFrontpageGraphLatestFilesEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltFrontpageGraphLatestFilesEndpointModel)` returns the same.
"""
mutable struct MyGdeltFrontpageGraphLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltFrontpageGraphLatestFilesEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltFrontpageGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Frontpage Graph (GFG), `GET /gdeltv3/gfg/alpha/<stamp>.LINKS.TXT.gz`.
This endpoint returns the links on the front pages of the news sites that GDELT scans
in one hour, one row per link, with the columns
[`GDELT_FRONTPAGE_GRAPH_COLUMNS`](@ref).

A file can be large: the file of `20240601120000` is 244 MB. Save a large file
with the [`download`](@ref) method. On 2026-12-12 the newest files held no rows,
and the table of such a file has no rows.

### Fields
- `stamp::String`: the hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20250601120000"`.

### Constructors
- `MyGdeltFrontpageGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltFrontpageGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltFrontpageGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltFrontpageGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GLOBAL FRONTPAGE GRAPH ABOVE HERE ================================= #

# === THE GLOBAL GEOGRAPHIC GRAPH AND THE GLOBAL ENTITY GRAPH BELOW HERE ==== #
"""
    mutable struct MyGdeltGeographicGraphFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the files of the Global Geographic Graph (GGG), `GET /gdeltv3/ggg/MASTERFILELIST.TXT`.
This endpoint returns every GGG file: one file per month from April 2017 to March
2020, and one file per day since April 2020.

### Fields
The model has no fields.

### Constructors
- `MyGdeltGeographicGraphFileListEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltGeographicGraphFileListEndpointModel)` returns the same.
"""
mutable struct MyGdeltGeographicGraphFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltGeographicGraphFileListEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltGeographicGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Geographic Graph (GGG), `GET /gdeltv3/ggg/<date>.ggg.v1.english.json.gz`.
Each row gives one mention of a place in an English-language article, with the
surrounding text. The date of the file identifies a daily or monthly archive.

The table has one column per key of the file: `DateTime`, `URL`, `Title`,
`LangCode`, `DocTone`, `DomainCountryCode`, `Location`, `Lat`, `Lon`,
`CountryCode`, `Adm1Code`, `Adm2Code`, `GeoType`, `ContextualText`, `the_geom`,
and `SharingImage`. A row that lacks a key, e.g. `Adm2Code`, has `missing` in the
column of that key.

A file can be large: the file of `20220601` is 232 MB, and GDELT gives the size
of a file of one month as 15 to 20 GB. Use [`download`](@ref) to save a monthly
archive to disk. The [`api`](@ref) method accepts the daily archives.

### Fields
- `date::String`: the day of the file, as 8 digits `yyyymmdd`, e.g. `"20261201"`. A file from before April 2020 holds a month, and its `date` is 6 digits `yyyymm`, e.g. `"201704"`.

### Constructors
- `MyGdeltGeographicGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltGeographicGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltGeographicGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    date::String

    # methods -
    MyGdeltGeographicGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltEntityGraphFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the files of the Global Entity Graph (GEG), `GET /gdeltv3/geg_gcnlapi/MASTERFILELIST.TXT`.
This endpoint returns every GEG file that GDELT has published since July 2016.

The list is about 95 MB. Give a `start` and a `stop` to get the files of a
window: the [`api`](@ref) method then saves the list to a temporary file and
reads the file line by line, so the whole list is never held in memory.

### Fields
- `start::Union{Nothing,DateTime}`: keep the files whose time is `start` or later, in UTC. Optional; `nothing` keeps the files from the first one on.
- `stop::Union{Nothing,DateTime}`: keep the files whose time is `stop` or earlier, in UTC. Optional; `nothing` keeps the files up to the newest one.

### Constructors
- `MyGdeltEntityGraphFileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltEntityGraphFileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltEntityGraphFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    start::Union{Nothing,DateTime}
    stop::Union{Nothing,DateTime}

    # methods -
    MyGdeltEntityGraphFileListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltEntityGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Global Entity Graph (GEG), `GET /gdeltv3/geg_gcnlapi/<stamp>.geg-gcnlapi.json.gz`.
This endpoint returns the entities that Google's Cloud Natural Language API found in a
sample of the articles, one row per article.

The table has one column per key of the file: `date`, `url`, `lang`, `polarity`,
`magnitude`, `score`, and `entities`. A value of `entities` is a list with one
entry per entity, with the keys `name`, `type`, `mid`, `wikipediaUrl`,
`numMentions`, and `avgSalience`.

The files from July 2016 to October 2019 are 15 minutes apart, and the later
files are one minute apart. GDELT does not write a file for every minute. On
2026-12-12 the newest file was `20261107050600`, and GDELT had published four
files since 2026-06-18.

### Fields
- `stamp::String`: the time of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20260618222300"`. The `name` column of the GEG file list starts with the stamp of each file.

### Constructors
- `MyGdeltEntityGraphFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltEntityGraphFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltEntityGraphFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltEntityGraphFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GLOBAL GEOGRAPHIC GRAPH AND THE GLOBAL ENTITY GRAPH ABOVE HERE ==== #

# === THE WEB NGRAMS BELOW HERE ============================================= #
"""
    mutable struct MyGdeltWebNGramsLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the latest files of the Web News NGrams dataset, `GET /gdeltv3/web/ngrams/LASTUPDATE.TXT`.
This endpoint returns the three files of the newest quarter hour: the words, the
two-word phrases, and the character sequences. The list gives no sizes and no
MD5 hashes.

### Fields
The model has no fields.

### Constructors
- `MyGdeltWebNGramsLatestFilesEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltWebNGramsLatestFilesEndpointModel)` returns the same.
"""
mutable struct MyGdeltWebNGramsLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltWebNGramsLatestFilesEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltWebNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of every file of the Web News NGrams dataset, `GET /gdeltv3/web/ngrams/MASTERFILELIST.TXT`.
This endpoint returns every Web News NGrams file that GDELT has published since
January 2019: three files per quarter hour.

The list is about 64 MB. Give a `start` and a `stop` to get the files of a
window: the [`api`](@ref) method then saves the list to a temporary file and
reads the file line by line, so the whole list is never held in memory.

### Fields
- `start::Union{Nothing,DateTime}`: keep the files whose time is `start` or later, in UTC. Optional; `nothing` keeps the files from the first one on.
- `stop::Union{Nothing,DateTime}`: keep the files whose time is `stop` or earlier, in UTC. Optional; `nothing` keeps the files up to the newest one.

### Constructors
- `MyGdeltWebNGramsFileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltWebNGramsFileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltWebNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    start::Union{Nothing,DateTime}
    stop::Union{Nothing,DateTime}

    # methods -
    MyGdeltWebNGramsFileListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltWebNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Web News NGrams dataset, `GET /gdeltv3/web/ngrams/<stamp>.<kind>.txt.gz`.
This endpoint returns how often each word, or each two-word phrase, appears in the
articles of one quarter hour, one row per language and word, with the columns
[`GDELT_WEB_NGRAM_COLUMNS`](@ref).

### Fields
- `stamp::String`: the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212144500"`.
- `kind::String`: `"1gram"` for the words, or `"2gram"` for the two-word phrases.

### Constructors
- `MyGdeltWebNGramsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltWebNGramsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltWebNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String
    kind::String

    # methods -
    MyGdeltWebNGramsFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltWebCharGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a character file of the Web News NGrams dataset, `GET /gdeltv3/web/ngrams/<stamp>.chargram.txt.gz`.
This endpoint returns how often each sequence of 1 to 5 characters appears in the
articles of one quarter hour, one row per language and sequence, with the columns
[`GDELT_WEB_CHARGRAM_COLUMNS`](@ref).

GDELT counts character sequences for the languages that are written without
spaces between words: Burmese, Chinese, Dzongkha, Japanese, Khmer, Laothian,
Thai, Tibetan, and Vietnamese.

### Fields
- `stamp::String`: the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212144500"`.

### Constructors
- `MyGdeltWebCharGramsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltWebCharGramsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltWebCharGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String

    # methods -
    MyGdeltWebCharGramsFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE WEB NGRAMS ABOVE HERE ============================================= #

# === THE NGRAMS OF TELEVISION AND RADIO NEWS BELOW HERE ==================== #
"""
    mutable struct MyGdeltTelevisionNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the files of the Television News NGrams dataset for one station, `GET /gdeltv3/iatv/ngrams/FILELIST-<station>.TXT`.
This endpoint returns every file of one station, newest file first: two files per
day, one of the words and one of the two-word phrases. On 2026-12-12 the list of
CNN ran from 2009-07-02 to 2024-10-10.

### Fields
- `station::String`: the identifier of the station in the Internet Archive's Television News Archive, e.g. `"CNN"`, `"FOXNEWS"`, or `"KGO"`. An identifier is letters and digits.

### Constructors
- `MyGdeltTelevisionNGramsFileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionNGramsFileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    station::String

    # methods -
    MyGdeltTelevisionNGramsFileListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Television News NGrams dataset, `GET /gdeltv3/iatv/ngrams/<date>.<station>.<kind>.txt.gz`.
This endpoint returns how often each word, or each two-word phrase, appears in the
closed captions of one station on one day, one row per half hour of airtime and
word, with the columns [`GDELT_TV_NGRAM_COLUMNS`](@ref).

### Fields
- `date::String`: the day of the file, as 8 digits `yyyymmdd`, e.g. `"20241010"`.
- `station::String`: the identifier of the station in the Internet Archive's Television News Archive, e.g. `"CNN"`. An identifier is letters and digits.
- `kind::String`: `"1gram"` for the words, or `"2gram"` for the two-word phrases.

### Constructors
- `MyGdeltTelevisionNGramsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionNGramsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    date::String
    station::String
    kind::String

    # methods -
    MyGdeltTelevisionNGramsFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionNGrams2FileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the files of the Television News NGrams 2.0 dataset for one day, `GET /gdeltv3/iatv/ngramsv2/<date>.txt`.
This endpoint returns the files of the shows that started on one day: five files per
show, of the phrases of one to five words. The `time` of a file is the time
that its show started. GDELT published a list for each day from 2009-07-02 to
2024-10-10.

The list of a day names itself in its first line, so the first row of the
table is the list, e.g. `20200601.txt`.

### Fields
- `date::String`: the day of the list, as 8 digits `yyyymmdd`, e.g. `"20200601"`.

### Constructors
- `MyGdeltTelevisionNGrams2FileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionNGrams2FileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionNGrams2FileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    date::String

    # methods -
    MyGdeltTelevisionNGrams2FileListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltTelevisionNGrams2FileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Television News NGrams 2.0 dataset, `GET /gdeltv3/iatv/ngramsv2/<show>.<kind>.v2.txt.gz`.
This endpoint returns how often each phrase appears in the closed captions of one
show, one row per 10 minutes of airtime and phrase, with the columns
[`GDELT_TV_NGRAM2_COLUMNS`](@ref).

### Fields
- `show::String`: the identifier of the show in the Internet Archive, e.g. `"ALJAZ_20200601_000000_NEWS_LIVE_-_30"`: the station, the day, the time that the show started, and the name of the show. The `name` column of the list of a day gives the identifier, as the part of the name before `.1gram`.
- `kind::String`: the number of words in a phrase: `"1gram"`, `"2gram"`, `"3gram"`, `"4gram"`, or `"5gram"`.

### Constructors
- `MyGdeltTelevisionNGrams2FileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltTelevisionNGrams2FileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltTelevisionNGrams2FileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    show::String
    kind::String

    # methods -
    MyGdeltTelevisionNGrams2FileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltRadioNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the files of the Radio News NGrams dataset for one day, `GET /gdeltv3/iaradio/ngrams/<date>.txt`.
This endpoint returns the files of the shows that started on one day: five files per
show, of the phrases of one to five words. The `time` of a file is the time
that its show started. GDELT published a list for each day from 2016-08-11 to
2023-08-16.

### Fields
- `date::String`: the day of the list, as 8 digits `yyyymmdd`, e.g. `"20200601"`.

### Constructors
- `MyGdeltRadioNGramsFileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltRadioNGramsFileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltRadioNGramsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    date::String

    # methods -
    MyGdeltRadioNGramsFileListEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltRadioNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Radio News NGrams dataset, `GET /gdeltv3/iaradio/ngrams/<show>.<kind>.txt.gz`.
This endpoint returns how often each phrase appears in the machine transcript of one
radio show, one row per 10 minutes of airtime and phrase, with the columns
[`GDELT_RADIO_NGRAM_COLUMNS`](@ref).

### Fields
- `show::String`: the identifier of the show in the Internet Archive, e.g. `"BBC_World_Service_20200601_000000"`: the station, the day, and the time that the show started. The `name` column of the list of a day gives the identifier, as the part of the name before `.1gram`.
- `kind::String`: the number of words in a phrase: `"1gram"`, `"2gram"`, `"3gram"`, `"4gram"`, or `"5gram"`.

### Constructors
- `MyGdeltRadioNGramsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltRadioNGramsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltRadioNGramsFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    show::String
    kind::String

    # methods -
    MyGdeltRadioNGramsFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE NGRAMS OF TELEVISION AND RADIO NEWS ABOVE HERE ==================== #

# === THE VISUAL GLOBAL KNOWLEDGE GRAPH BELOW HERE ========================== #
"""
    mutable struct MyGdeltVisualGkgLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the latest file of the Visual Global Knowledge Graph (VGKG), `GET /gdeltv2_cloudvision/lastupdate.txt`.
This endpoint returns the newest VGKG file, with its size and its MD5 hash. GDELT
stopped publishing the VGKG in February 2022, and the newest file is
`20220222160000.imagetags.csv.gz`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltVisualGkgLatestFilesEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltVisualGkgLatestFilesEndpointModel)` returns the same.
"""
mutable struct MyGdeltVisualGkgLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltVisualGkgLatestFilesEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltVisualGkgFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

Endpoint model for a file of the Visual Global Knowledge Graph (VGKG), `GET /gdeltv2_cloudvision/<stamp>.imagetags.csv.gz`.
This endpoint returns what Google's Cloud Vision API found in the images of the
articles of one quarter hour, one row per image, with the columns
[`GDELT_VISUAL_GKG_COLUMNS`](@ref). GDELT published the files from 2015-12-28 to
2022-02-22.

GDELT changed the name of the files twice: a file from 2016-02-12 21:30 to
2016-10-01 15:45 is `<stamp>.imagetagsv1.csv.gz`. The [`url`](@ref) method picks
the name from the stamp.

The earliest files have nine columns through `OCR`. The 11-column files have
`LangHints` and `RawJSON` after `OCR`, and the 12-column files also have
`WidthHeight` before `RawJSON`.

### Fields
- `stamp::String`: the quarter hour of the file, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20220222160000"`.
- `translated::Bool`: The value `true` asks for the images of the articles that GDELT translated into English, `GET /gdeltv2_cloudvision/<stamp>.translation.imagetags.csv.gz`. GDELT published those files until 2016-10-01. The default is `false`.

### Constructors
- `MyGdeltVisualGkgFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltVisualGkgFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltVisualGkgFileEndpointModel <: AbstractGdeltGraphFileEndpointModel

    # data -
    stamp::String
    translated::Bool

    # methods -
    MyGdeltVisualGkgFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE VISUAL GLOBAL KNOWLEDGE GRAPH ABOVE HERE ========================== #

# === THE LOOKUP TABLES BELOW HERE ========================================== #
"""
    mutable struct MyGdeltThemesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the lookup table of the themes of the Global Knowledge Graph (GKG), `GET /api/v2/guides/LOOKUP-GKGTHEMES.TXT`.
This endpoint returns the GKG themes, one row per theme, most frequent theme first,
with the columns `theme` and `count`. The `count` is GDELT's count of the
articles with the theme.

Use a theme in the query of a DOC 2.0 model as `theme:<theme>`, e.g.
`theme:ECON_INFLATION`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltThemesLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltThemesLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltThemesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltThemesLookupEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltCountriesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the lookup table of the countries, `GET /api/v2/guides/LOOKUP-COUNTRIES.TXT`.
This endpoint returns the countries that the query APIs know, one row per country,
with the columns `code` and `name`. The `code` is the two-letter FIPS code of
the country, e.g. `AF` for Afghanistan.

Use a code in the query of a DOC 2.0 model as `sourcecountry:<code>`, e.g.
`sourcecountry:AF`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltCountriesLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltCountriesLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltCountriesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltCountriesLookupEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltLanguagesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the lookup table of the languages, `GET /api/v2/guides/LOOKUP-LANGUAGES.TXT`.
This endpoint returns the languages that the query APIs know, one row per language,
with the columns `code` and `name`. The `code` is three letters, e.g. `afr` for
Afrikaans.

Use a code in the query of a DOC 2.0 model as `sourcelang:<code>`, e.g.
`sourcelang:afr`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltLanguagesLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltLanguagesLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltLanguagesLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltLanguagesLookupEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltImageTagsLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the lookup table of the image tags, `GET /api/v2/guides/LOOKUP-IMAGETAGS.TXT`.
This endpoint returns the tags that Google's Cloud Vision API gives to the images of
the articles, one row per tag, most frequent tag first, with the columns `tag`
and `count`. The `count` is GDELT's count of the images with the tag.

Use a tag in the query of a DOC 2.0 model as `imagetag:"<tag>"`, e.g.
`imagetag:"person"`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltImageTagsLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltImageTagsLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltImageTagsLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltImageTagsLookupEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltImageWebTagsLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the lookup table of the image web tags, `GET /api/v2/guides/LOOKUP-IMAGEWEBTAGS.TXT`.
This endpoint returns the tags that Google's Cloud Vision API gives to the images of
the articles from the text of the web pages that show each image, one row per
tag, most frequent tag first, with the columns `tag` and `count`. The `count`
is GDELT's count of the images with the tag.

Use a tag in the query of a DOC 2.0 model as `imagewebtag:"<tag>"`, e.g.
`imagewebtag:"News"`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltImageWebTagsLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltImageWebTagsLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltImageWebTagsLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltImageWebTagsLookupEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltGcamCodebookLookupEndpointModel <: AbstractGdeltLookupEndpointModel

Endpoint model for the codebook of the Global Content Analysis Measures (GCAM), `GET /documentation/GCAM-MASTER-CODEBOOK.TXT`.
This endpoint returns the dimensions that GCAM measures in each article, one row per
dimension, with the columns [`GDELT_GCAM_COLUMNS`](@ref).

The `GCAM` column of a GKG file names a dimension by its `Variable`, e.g.
`c1.1`.

### Fields
The model has no fields.

### Constructors
- `MyGdeltGcamCodebookLookupEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltGcamCodebookLookupEndpointModel)` returns the same.
"""
mutable struct MyGdeltGcamCodebookLookupEndpointModel <: AbstractGdeltLookupEndpointModel

    # methods -
    MyGdeltGcamCodebookLookupEndpointModel() = new(); # the model has no fields
end

# === THE LOOKUP TABLES ABOVE HERE ========================================== #
