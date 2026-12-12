# =============================================================================
# GdeltSDK | the models of the file feeds
# =============================================================================
# GDELT publishes its data as files on data.gdeltproject.org. A file feed has
# two kinds of endpoint: a file list, which names the files that GDELT has
# published, and a file, which holds the records. One model for each.
#
# GDELT 2.0 publishes a batch of three files every 15 minutes: the events, the
# mentions of those events, and the Global Knowledge Graph (GKG). A batch is
# named by its stamp, the 14 digits yyyymmddHHMMSS of the quarter hour in UTC,
# e.g. 20261212141500. A second batch, with the word "translation" in its file
# names, holds the same three tables for the articles that GDELT translated
# from other languages into English.
#
# GDELT 1.0 is the older feed, which GDELT still publishes once a day: an events
# file, a GKG file, and a GKG counts file for each day since April 2013, and
# one events file per month or per year for the time before. The 1.0 feed has
# no latest-files list. Each of its two folders, events/ and gkg/, has a list
# of the MD5 hashes of its files and a list of their sizes.
#
# The files are tab-delimited. The 2.0 files and the 1.0 events files have no
# header row, and the constants in this file give the names of their columns.
# =============================================================================

# === THE COLUMNS OF THE GDELT 2.0 FILES BELOW HERE ========================== #
"""
    GDELT_EVENT_COLUMNS

The names of the 61 columns of a GDELT 2.0 events file, in the order of the file.

The fields are described in "The GDELT Event Database Data Format Codebook
V2.0" (`documentation/GDELT-Event_Codebook-V2.0.pdf` on `data.gdeltproject.org`),
pages 2 to 8. The codebook describes the fields of the first actor, and says
that the second actor and the three locations have the same fields. The names
are spelled as in GDELT's header file for the events table,
`CSV.header.dailyupdates.txt`, with the three `ADM2Code` columns that GDELT 2.0
added. So the first two columns are `GLOBALEVENTID` and `SQLDATE`, which the
codebook calls `GlobalEventID` and `Day`.
"""
const GDELT_EVENT_COLUMNS = [
    "GLOBALEVENTID", "SQLDATE", "MonthYear", "Year", "FractionDate",
    "Actor1Code", "Actor1Name", "Actor1CountryCode", "Actor1KnownGroupCode", "Actor1EthnicCode",
    "Actor1Religion1Code", "Actor1Religion2Code", "Actor1Type1Code", "Actor1Type2Code", "Actor1Type3Code",
    "Actor2Code", "Actor2Name", "Actor2CountryCode", "Actor2KnownGroupCode", "Actor2EthnicCode",
    "Actor2Religion1Code", "Actor2Religion2Code", "Actor2Type1Code", "Actor2Type2Code", "Actor2Type3Code",
    "IsRootEvent", "EventCode", "EventBaseCode", "EventRootCode", "QuadClass",
    "GoldsteinScale", "NumMentions", "NumSources", "NumArticles", "AvgTone",
    "Actor1Geo_Type", "Actor1Geo_FullName", "Actor1Geo_CountryCode", "Actor1Geo_ADM1Code", "Actor1Geo_ADM2Code",
    "Actor1Geo_Lat", "Actor1Geo_Long", "Actor1Geo_FeatureID",
    "Actor2Geo_Type", "Actor2Geo_FullName", "Actor2Geo_CountryCode", "Actor2Geo_ADM1Code", "Actor2Geo_ADM2Code",
    "Actor2Geo_Lat", "Actor2Geo_Long", "Actor2Geo_FeatureID",
    "ActionGeo_Type", "ActionGeo_FullName", "ActionGeo_CountryCode", "ActionGeo_ADM1Code", "ActionGeo_ADM2Code",
    "ActionGeo_Lat", "ActionGeo_Long", "ActionGeo_FeatureID",
    "DATEADDED", "SOURCEURL",
];

"""
    GDELT_MENTION_COLUMNS

The names of the 16 columns of a GDELT 2.0 mentions file, in the order of the
file. A row is one mention of an event in one article.

The fields are described in "The GDELT Event Database Data Format Codebook
V2.0" (`documentation/GDELT-Event_Codebook-V2.0.pdf` on `data.gdeltproject.org`),
pages 9 to 11. The first column is spelled `GLOBALEVENTID`, as in the events
file, so that the two tables join on that column.
"""
const GDELT_MENTION_COLUMNS = [
    "GLOBALEVENTID", "EventTimeDate", "MentionTimeDate", "MentionType", "MentionSourceName",
    "MentionIdentifier", "SentenceID", "Actor1CharOffset", "Actor2CharOffset", "ActionCharOffset",
    "InRawText", "Confidence", "MentionDocLen", "MentionDocTone", "MentionDocTranslationInfo",
    "Extras",
];

"""
    GDELT_GKG_COLUMNS

The names of the 27 columns of a GDELT 2.0 Global Knowledge Graph (GKG) file,
in the order of the file. A row is one article.

The fields are described in "The GDELT Global Knowledge Graph (GKG) Data Format
Codebook V2.1" (`documentation/GDELT-Global_Knowledge_Graph_Codebook-V2.1.pdf`
on `data.gdeltproject.org`), pages 5 to 15. The codebook writes each name in
capitals with a version in front, e.g. `V2.1DATE` and `V2ENHANCEDTHEMES`. A
name with a period cannot be written as `table.name` in Julia, so the names
here are the ones of GDELT's BigQuery table `gdelt-bq.gdeltv2.gkg`:

| Column | Codebook name | Column | Codebook name |
|---|---|---|---|
| `GKGRECORDID` | `GKGRECORDID` | `V2Organizations` | `V2ENHANCEDORGANIZATIONS` |
| `DATE` | `V2.1DATE` | `V2Tone` | `V1.5TONE` |
| `SourceCollectionIdentifier` | `V2SOURCECOLLECTIONIDENTIFIER` | `Dates` | `V2.1ENHANCEDDATES` |
| `SourceCommonName` | `V2SOURCECOMMONNAME` | `GCAM` | `V2GCAM` |
| `DocumentIdentifier` | `V2DOCUMENTIDENTIFIER` | `SharingImage` | `V2.1SHARINGIMAGE` |
| `Counts` | `V1COUNTS` | `RelatedImages` | `V2.1RELATEDIMAGES` |
| `V2Counts` | `V2.1COUNTS` | `SocialImageEmbeds` | `V2.1SOCIALIMAGEEMBEDS` |
| `Themes` | `V1THEMES` | `SocialVideoEmbeds` | `V2.1SOCIALVIDEOEMBEDS` |
| `V2Themes` | `V2ENHANCEDTHEMES` | `Quotations` | `V2.1QUOTATIONS` |
| `Locations` | `V1LOCATIONS` | `AllNames` | `V2.1ALLNAMES` |
| `V2Locations` | `V2ENHANCEDLOCATIONS` | `Amounts` | `V2.1AMOUNTS` |
| `Persons` | `V1PERSONS` | `TranslationInfo` | `V2.1TRANSLATIONINFO` |
| `V2Persons` | `V2ENHANCEDPERSONS` | `Extras` | `V2EXTRASXML` |
| `Organizations` | `V1ORGANIZATIONS` | | |
"""
const GDELT_GKG_COLUMNS = [
    "GKGRECORDID", "DATE", "SourceCollectionIdentifier", "SourceCommonName", "DocumentIdentifier",
    "Counts", "V2Counts", "Themes", "V2Themes", "Locations",
    "V2Locations", "Persons", "V2Persons", "Organizations", "V2Organizations",
    "V2Tone", "Dates", "GCAM", "SharingImage", "RelatedImages",
    "SocialImageEmbeds", "SocialVideoEmbeds", "Quotations", "AllNames", "Amounts",
    "TranslationInfo", "Extras",
];

# === THE COLUMNS OF THE GDELT 2.0 FILES ABOVE HERE ========================== #

# === THE COLUMNS OF THE GDELT 1.0 FILES BELOW HERE ========================== #
"""
    GDELT_V1_EVENT_COLUMNS

The names of the 58 columns of a GDELT 1.0 events file of one day, in the order
of the file, from GDELT's header file `CSV.header.dailyupdates.txt`
(`https://www.gdeltproject.org/data/lookups/`). The columns are those of
[`GDELT_EVENT_COLUMNS`](@ref) without the three `ADM2Code` columns.

An events file of a month or of a year, which GDELT published for the time
before April 2013, has the first 57 columns: it has no `SOURCEURL`
(`CSV.header.historical.txt` in the same folder).
"""
const GDELT_V1_EVENT_COLUMNS = [
    "GLOBALEVENTID", "SQLDATE", "MonthYear", "Year", "FractionDate",
    "Actor1Code", "Actor1Name", "Actor1CountryCode", "Actor1KnownGroupCode", "Actor1EthnicCode",
    "Actor1Religion1Code", "Actor1Religion2Code", "Actor1Type1Code", "Actor1Type2Code", "Actor1Type3Code",
    "Actor2Code", "Actor2Name", "Actor2CountryCode", "Actor2KnownGroupCode", "Actor2EthnicCode",
    "Actor2Religion1Code", "Actor2Religion2Code", "Actor2Type1Code", "Actor2Type2Code", "Actor2Type3Code",
    "IsRootEvent", "EventCode", "EventBaseCode", "EventRootCode", "QuadClass",
    "GoldsteinScale", "NumMentions", "NumSources", "NumArticles", "AvgTone",
    "Actor1Geo_Type", "Actor1Geo_FullName", "Actor1Geo_CountryCode", "Actor1Geo_ADM1Code",
    "Actor1Geo_Lat", "Actor1Geo_Long", "Actor1Geo_FeatureID",
    "Actor2Geo_Type", "Actor2Geo_FullName", "Actor2Geo_CountryCode", "Actor2Geo_ADM1Code",
    "Actor2Geo_Lat", "Actor2Geo_Long", "Actor2Geo_FeatureID",
    "ActionGeo_Type", "ActionGeo_FullName", "ActionGeo_CountryCode", "ActionGeo_ADM1Code",
    "ActionGeo_Lat", "ActionGeo_Long", "ActionGeo_FeatureID",
    "DATEADDED", "SOURCEURL",
];

"""
    GDELT_V1_GKG_COLUMNS

The names of the 11 columns of a GDELT 1.0 Global Knowledge Graph (GKG) file,
as the header row of the file gives them. A row is one set of articles that
share their themes, locations, people, and organizations.
"""
const GDELT_V1_GKG_COLUMNS = [
    "DATE", "NUMARTS", "COUNTS", "THEMES", "LOCATIONS", "PERSONS",
    "ORGANIZATIONS", "TONE", "CAMEOEVENTIDS", "SOURCES", "SOURCEURLS",
];

"""
    GDELT_V1_GKG_COUNT_COLUMNS

The names of the 15 columns of a GDELT 1.0 GKG counts file, as the header row
of the file gives them. A row is one count that an article reports, e.g. a
number of people who were evacuated, with the place of the count.
"""
const GDELT_V1_GKG_COUNT_COLUMNS = [
    "DATE", "NUMARTS", "COUNTTYPE", "NUMBER", "OBJECTTYPE",
    "GEO_TYPE", "GEO_FULLNAME", "GEO_COUNTRYCODE", "GEO_ADM1CODE", "GEO_LAT",
    "GEO_LONG", "GEO_FEATUREID", "CAMEOEVENTIDS", "SOURCES", "SOURCEURLS",
];

# === THE COLUMNS OF THE GDELT 1.0 FILES ABOVE HERE ========================== #

# === THE GDELT 2.0 FILE LISTS BELOW HERE ==================================== #
"""
    mutable struct MyGdeltLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the latest GDELT 2.0 files, `GET /gdeltv2/lastupdate.txt`.
This endpoint returns the three files of the newest batch: the events file, the
mentions file, and the GKG file. GDELT rewrites the list every 15 minutes.

### Fields
- `translated::Bool`: The value `true` asks for the newest batch of the translated articles, `GET /gdeltv2/lastupdate-translation.txt`. The default is `false`.

### Constructors
- `MyGdeltLatestFilesEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltLatestFilesEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltLatestFilesEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    translated::Bool

    # methods -
    MyGdeltLatestFilesEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltMasterFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of every GDELT 2.0 file, `GET /gdeltv2/masterfilelist.txt`.
This endpoint returns every events, mentions, and GKG file that GDELT 2.0 has
published since February 2015.

The list is about 130 MB. Give a `start` and a `stop` to get the files of a
window: the [`api`](@ref) method then saves the list to a temporary file and
reads the file line by line, so the whole list is never held in memory.

### Fields
- `translated::Bool`: The value `true` asks for the list of the files of the translated articles, `GET /gdeltv2/masterfilelist-translation.txt`. The default is `false`.
- `start::Union{Nothing,DateTime}`: keep the files whose time is `start` or later, in UTC. Optional; `nothing` keeps the files from the first one on.
- `stop::Union{Nothing,DateTime}`: keep the files whose time is `stop` or earlier, in UTC. Optional; `nothing` keeps the files up to the newest one.

### Constructors
- `MyGdeltMasterFileListEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltMasterFileListEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltMasterFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # data -
    translated::Bool
    start::Union{Nothing,DateTime}
    stop::Union{Nothing,DateTime}

    # methods -
    MyGdeltMasterFileListEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GDELT 2.0 FILE LISTS ABOVE HERE ==================================== #

# === THE GDELT 2.0 FILES BELOW HERE ========================================= #
"""
    mutable struct MyGdeltEventsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 2.0 events file, `GET /gdeltv2/<stamp>.export.CSV.zip`.
This endpoint returns the events that GDELT coded from the articles of one
quarter hour, one row per event, with the columns [`GDELT_EVENT_COLUMNS`](@ref).

### Fields
- `stamp::String`: the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212141500"`. The `name` column of the latest-files list starts with the stamp.
- `translated::Bool`: The value `true` asks for the events of the translated articles, `GET /gdeltv2/<stamp>.translation.export.CSV.zip`. The default is `false`.

### Constructors
- `MyGdeltEventsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltEventsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltEventsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    stamp::String
    translated::Bool

    # methods -
    MyGdeltEventsFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltMentionsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 2.0 mentions file, `GET /gdeltv2/<stamp>.mentions.CSV.zip`.
This endpoint returns the mentions of events in the articles of one quarter
hour, one row per mention, with the columns [`GDELT_MENTION_COLUMNS`](@ref).

### Fields
- `stamp::String`: the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212141500"`.
- `translated::Bool`: The value `true` asks for the mentions in the translated articles, `GET /gdeltv2/<stamp>.translation.mentions.CSV.zip`. The default is `false`.

### Constructors
- `MyGdeltMentionsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltMentionsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltMentionsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    stamp::String
    translated::Bool

    # methods -
    MyGdeltMentionsFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltGkgFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 2.0 Global Knowledge Graph (GKG) file, `GET /gdeltv2/<stamp>.gkg.csv.zip`.
This endpoint returns the articles of one quarter hour, one row per article,
with the themes, people, organizations, locations, and tone that GDELT found in
each article. The columns are [`GDELT_GKG_COLUMNS`](@ref).

### Fields
- `stamp::String`: the quarter hour of the batch, as 14 digits `yyyymmddHHMMSS` in UTC, e.g. `"20261212141500"`.
- `translated::Bool`: The value `true` asks for the translated articles, `GET /gdeltv2/<stamp>.translation.gkg.csv.zip`. The default is `false`.

### Constructors
- `MyGdeltGkgFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltGkgFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltGkgFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    stamp::String
    translated::Bool

    # methods -
    MyGdeltGkgFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GDELT 2.0 FILES ABOVE HERE ========================================= #

# === THE GDELT 1.0 FILE LISTS BELOW HERE ==================================== #
"""
    mutable struct MyGdeltV1EventsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the GDELT 1.0 events files, `GET /events/md5sums` and `GET /events/filesizes`.
This endpoint returns every GDELT 1.0 events file: one file per day since
April 2013, one file per month from 2006 to March 2013, one file per year from
1979 to 2005, and the file of all those years in a reduced form.

GDELT keeps the MD5 hashes and the sizes of the files in two lists. The
[`api`](@ref) method requests both lists and joins them on the name of the file.

### Fields
The model has no fields.

### Constructors
- `MyGdeltV1EventsFileListEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltV1EventsFileListEndpointModel)` returns the same.
"""
mutable struct MyGdeltV1EventsFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltV1EventsFileListEndpointModel() = new(); # the model has no fields
end

"""
    mutable struct MyGdeltV1GkgFileListEndpointModel <: AbstractGdeltFileListEndpointModel

Endpoint model for the list of the GDELT 1.0 Global Knowledge Graph (GKG) files, `GET /gkg/md5sums` and `GET /gkg/filesizes`.
This endpoint returns every GDELT 1.0 GKG file and GKG counts file: one of each per day since April 2013.

GDELT keeps the MD5 hashes and the sizes of the files in two lists. The
[`api`](@ref) method requests both lists and joins them on the name of the file.

### Fields
The model has no fields.

### Constructors
- `MyGdeltV1GkgFileListEndpointModel()`: returns an instance, which is complete, because the model has no fields.
  The call `build(MyGdeltV1GkgFileListEndpointModel)` returns the same.
"""
mutable struct MyGdeltV1GkgFileListEndpointModel <: AbstractGdeltFileListEndpointModel

    # methods -
    MyGdeltV1GkgFileListEndpointModel() = new(); # the model has no fields
end

# === THE GDELT 1.0 FILE LISTS ABOVE HERE ==================================== #

# === THE GDELT 1.0 FILES BELOW HERE ========================================= #
"""
    mutable struct MyGdeltV1EventsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 1.0 events file, `GET /events/<name>.export.CSV.zip` for the file of a day,
and `GET /events/<name>.zip` for the file of a month or of a year.
This endpoint returns the events of that day, month, or year, one row per event,
with the columns [`GDELT_V1_EVENT_COLUMNS`](@ref).

### Fields
- `name::String`: the period of the file: a day as 8 digits `yyyymmdd` (from `"20130401"` on), a month as 6 digits `yyyymm` (`"200601"` to `"201303"`), or a year as 4 digits `yyyy` (`"1979"` to `"2005"`). The list of the GDELT 1.0 events files names the files that exist.

  The name `"GDELT.MASTERREDUCEDV2.1979-2013"` is the file of all years in a reduced form, which is 1.1 GB. The [`download`](@ref) method saves that file. The [`api`](@ref) method refuses it, because the file does not fit a table in memory.

### Constructors
- `MyGdeltV1EventsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltV1EventsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltV1EventsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    name::String

    # methods -
    MyGdeltV1EventsFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltV1GkgFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 1.0 Global Knowledge Graph (GKG) file, `GET /gkg/<date>.gkg.csv.zip`.
This endpoint returns the GKG of one day, with the columns [`GDELT_V1_GKG_COLUMNS`](@ref).

### Fields
- `date::String`: the day of the file, as 8 digits `yyyymmdd`, from `"20130401"` on.

### Constructors
- `MyGdeltV1GkgFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltV1GkgFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltV1GkgFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    date::String

    # methods -
    MyGdeltV1GkgFileEndpointModel() = new(); # empty, the build method sets the fields
end

"""
    mutable struct MyGdeltV1GkgCountsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

Endpoint model for a GDELT 1.0 GKG counts file, `GET /gkg/<date>.gkgcounts.csv.zip`.
This endpoint returns the counts that the articles of one day report, one row
per count, with the columns [`GDELT_V1_GKG_COUNT_COLUMNS`](@ref).

### Fields
- `date::String`: the day of the file, as 8 digits `yyyymmdd`, from `"20130401"` on.

### Constructors
- `MyGdeltV1GkgCountsFileEndpointModel()`: returns an empty instance. Use the [`build`](@ref) method,
  `build(MyGdeltV1GkgCountsFileEndpointModel, data::NamedTuple)`, to fill in the fields and to check them.
"""
mutable struct MyGdeltV1GkgCountsFileEndpointModel <: AbstractGdeltEventsFileEndpointModel

    # data -
    date::String

    # methods -
    MyGdeltV1GkgCountsFileEndpointModel() = new(); # empty, the build method sets the fields
end

# === THE GDELT 1.0 FILES ABOVE HERE ========================================= #
