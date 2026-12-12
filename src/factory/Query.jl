# =============================================================================
# GdeltSDK | the build(...) and url(...) methods of the query APIs
# =============================================================================
# One build method, one _assert_endpoint method, and one url method for each
# model in src/types/Query.jl.
#
# The package asks every query API for JSON: each url method sets format=json,
# and the mode of its model. Neither is a field of a model.
# =============================================================================
# --- PRIVATE METHODS BELOW HERE ------------------------------------------------------------------------------- #

# the path of the DOC 2.0 API -
const _GDELT_DOC_PATH = "/api/v2/doc/doc";

# the units of a DOC 2.0 timespan -
const _GDELT_DOC_TIMESPAN_UNITS = ["min", "h", "hours", "d", "days", "w", "weeks", "m", "months"];

# the orders that DOC 2.0 sorts a list of articles in -
const _GDELT_DOC_SORTS = ["datedesc", "dateasc", "tonedesc", "toneasc", "hybridrel"];

"""
    _query_options(query::String, mode::String) -> Vector{Pair{String,String}}

The three options that start the query string of every query API request, in
order: the search query, the mode, and `format=json`.
"""
function _query_options(query::String, mode::String)::Vector{Pair{String,String}}

    return ["query" => query, "mode" => mode, "format" => "json"];
end

# the paths of the Context 2.0, TV 2.0, TV AI, and GKG GeoJSON 1.0 APIs -
const _GDELT_CONTEXT_PATH = "/api/v2/context/context";
const _GDELT_TV_PATH = "/api/v2/tv/tv";
const _GDELT_TVAI_PATH = "/api/v2/tvai/tvai";
const _GDELT_GEOJSON_PATH = "/api/v1/gkg_geojson";

# the orders that the Context 2.0 API and the two television APIs sort a list in -
const _GDELT_DATE_SORTS = ["datedesc", "dateasc"];

# the units of a timespan of the two television APIs -
const _GDELT_TV_TIMESPAN_UNITS = ["h", "hours", "d", "days", "w", "weeks", "m", "months", "y", "years"];

# the values of datacomb, datanorm, and dateres of the two television APIs -
const _GDELT_TV_COMBINATIONS = ["combined", "sep"];
const _GDELT_TV_NORMS = ["perc", "raw"];
const _GDELT_TV_RESOLUTIONS = ["hour", "day", "week", "month", "year"];

# the time zones that the two television APIs take, as offsets from UTC -
const _GDELT_TV_TIMEZONES = ["-12:00", "-11:00", "-10:00", "-09:30", "-09:00", "-08:00", "-07:00", "-06:00",
    "-05:00", "-04:00", "-03:30", "-03:00", "-02:30", "-02:00", "-01:00", "+00:00", "+01:00", "+02:00",
    "+03:00", "+03:30", "+04:00", "+04:30", "+05:00", "+05:30", "+05:45", "+06:00", "+06:30", "+07:00",
    "+08:00", "+08:45", "+09:00", "+09:30", "+10:00", "+10:30", "+11:00", "+12:00", "+12:45", "+13:00",
    "+13:45", "+14:00"];

# the fields that the GKG GeoJSON 1.0 API can put into a record -
const _GDELT_GEOJSON_FIELDS = ["name", "geores", "url", "oneurl", "domain", "sharingimage", "lang", "themes",
    "names", "tone", "wordcount", "numcounts"];

"""
    _mode_options(mode::String) -> Vector{Pair{String,String}}

The two options that start the query string of a request that has no search
query, in order: the mode, and `format=json`.
"""
function _mode_options(mode::String)::Vector{Pair{String,String}}

    return ["mode" => mode, "format" => "json"];
end

"""
    _add_flag!(options::Vector{Pair{String,String}}, key::String, value::Union{Nothing,Bool},
        text::String) -> Vector{Pair{String,String}}

Add `key => text` to the options of a query string when `value` is `true`. GDELT
writes a switch as a word, e.g. `last24=yes` or `isquote=1`, and reads a
request without the key as the switch turned off, so a `value` of `false` or
`nothing` adds no option.
"""
function _add_flag!(options::Vector{Pair{String,String}}, key::String, value::Union{Nothing,Bool},
    text::String)::Vector{Pair{String,String}}

    if (isnothing(value) == true || value == false)
        return options;
    end

    push!(options, key => text);
    return options;
end

"""
    _escaped_list(value::String) -> String

The text `value` percent-encoded for a query string, with its commas left as
they are. The GKG GeoJSON 1.0 API separates the terms of its `QUERY` and the
fields of its `OUTPUTFIELDS` with commas, and GDELT's documentation writes
those commas unencoded.
"""
function _escaped_list(value::String)::String

    pieces = String[];
    for piece ∈ split(value, ',')
        push!(pieces, HTTP.escapeuri(piece));
    end

    return join(pieces, ",");
end

# === THE CHECKS OF EACH MODEL BELOW HERE ==================================== #

# DOC 2.0, mode ArtList -
function _assert_endpoint(model::MyGdeltDocArticleListEndpointModel)::MyGdeltDocArticleListEndpointModel

    name = "MyGdeltDocArticleListEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 250, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DOC_SORTS, "sort", name);

    return model;
end

# DOC 2.0, mode ImageCollage -
function _assert_endpoint(model::MyGdeltDocImageCollageEndpointModel)::MyGdeltDocImageCollageEndpointModel

    name = "MyGdeltDocImageCollageEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 250, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DOC_SORTS, "sort", name);

    return model;
end

# DOC 2.0, mode ImageCollageInfo -
function _assert_endpoint(model::MyGdeltDocImageCollageInfoEndpointModel)::MyGdeltDocImageCollageInfoEndpointModel

    name = "MyGdeltDocImageCollageInfoEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 250, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DOC_SORTS, "sort", name);

    return model;
end

# DOC 2.0, mode ImageCollageShare -
function _assert_endpoint(model::MyGdeltDocImageCollageShareEndpointModel)::MyGdeltDocImageCollageShareEndpointModel

    name = "MyGdeltDocImageCollageShareEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 250, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DOC_SORTS, "sort", name);

    return model;
end

# DOC 2.0, mode TimelineVol -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeEndpointModel)::MyGdeltDocTimelineVolumeEndpointModel

    name = "MyGdeltDocTimelineVolumeEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineVolRaw -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeRawEndpointModel)::MyGdeltDocTimelineVolumeRawEndpointModel

    name = "MyGdeltDocTimelineVolumeRawEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineVolInfo -
function _assert_endpoint(model::MyGdeltDocTimelineVolumeInfoEndpointModel)::MyGdeltDocTimelineVolumeInfoEndpointModel

    name = "MyGdeltDocTimelineVolumeInfoEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineTone -
function _assert_endpoint(model::MyGdeltDocTimelineToneEndpointModel)::MyGdeltDocTimelineToneEndpointModel

    name = "MyGdeltDocTimelineToneEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineLang -
function _assert_endpoint(model::MyGdeltDocTimelineLanguageEndpointModel)::MyGdeltDocTimelineLanguageEndpointModel

    name = "MyGdeltDocTimelineLanguageEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode TimelineSourceCountry -
function _assert_endpoint(model::MyGdeltDocTimelineSourceCountryEndpointModel)::MyGdeltDocTimelineSourceCountryEndpointModel

    name = "MyGdeltDocTimelineSourceCountryEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the smoothing of the timeline -
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);

    return model;
end

# DOC 2.0, mode ToneChart -
function _assert_endpoint(model::MyGdeltDocToneChartEndpointModel)::MyGdeltDocToneChartEndpointModel

    name = "MyGdeltDocToneChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# DOC 2.0, mode WordCloudImageTags -
function _assert_endpoint(model::MyGdeltDocWordCloudImageTagsEndpointModel)::MyGdeltDocWordCloudImageTagsEndpointModel

    name = "MyGdeltDocWordCloudImageTagsEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# DOC 2.0, mode WordCloudImageWebTags -
function _assert_endpoint(model::MyGdeltDocWordCloudImageWebTagsEndpointModel)::MyGdeltDocWordCloudImageWebTagsEndpointModel

    name = "MyGdeltDocWordCloudImageWebTagsEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# Context 2.0, mode ArtList -
function _assert_endpoint(model::MyGdeltContextArticleListEndpointModel)::MyGdeltContextArticleListEndpointModel

    name = "MyGdeltContextArticleListEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_DOC_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size, the language, and the order of the list -
    _assert_between(model.maxrecords, 1, 200, "maxrecords", name);
    _assert_text(model.searchlang, "searchlang", name);
    _assert_one_of(model.sort, _GDELT_DATE_SORTS, "sort", name);

    return model;
end

# TV 2.0, mode ClipGallery -
function _assert_endpoint(model::MyGdeltTelevisionClipGalleryEndpointModel)::MyGdeltTelevisionClipGalleryEndpointModel

    name = "MyGdeltTelevisionClipGalleryEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 3000, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DATE_SORTS, "sort", name);

    return model;
end

# TV 2.0, mode ShowChart -
function _assert_endpoint(model::MyGdeltTelevisionShowChartEndpointModel)::MyGdeltTelevisionShowChartEndpointModel

    name = "MyGdeltTelevisionShowChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode StationChart -
function _assert_endpoint(model::MyGdeltTelevisionStationChartEndpointModel)::MyGdeltTelevisionStationChartEndpointModel

    name = "MyGdeltTelevisionStationChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode StationDetails -
function _assert_endpoint(model::MyGdeltTelevisionStationDetailsEndpointModel)::MyGdeltTelevisionStationDetailsEndpointModel

    return model;
end

# TV 2.0, mode TimelineVol -
function _assert_endpoint(model::MyGdeltTelevisionTimelineVolumeEndpointModel)::MyGdeltTelevisionTimelineVolumeEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode TimelineVolHeatmap -
function _assert_endpoint(model::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel)::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode TimelineVolStream -
function _assert_endpoint(model::MyGdeltTelevisionTimelineVolumeStreamEndpointModel)::MyGdeltTelevisionTimelineVolumeStreamEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeStreamEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode TimelineVolNorm -
function _assert_endpoint(model::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel)::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.datanorm, _GDELT_TV_NORMS, "datanorm", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV 2.0, mode TrendingTopics -
function _assert_endpoint(model::MyGdeltTelevisionTrendingTopicsEndpointModel)::MyGdeltTelevisionTrendingTopicsEndpointModel

    return model;
end

# TV 2.0, mode WordCloud -
function _assert_endpoint(model::MyGdeltTelevisionWordCloudEndpointModel)::MyGdeltTelevisionWordCloudEndpointModel

    name = "MyGdeltTelevisionWordCloudEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# TV AI, mode CapNlpEntityDetails -
function _assert_endpoint(model::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel)::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel

    name = "MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel";
    _assert_built(model, name);

    # the size of the list -
    _assert_at_least(model.maxrecords, 1, "maxrecords", name);

    return model;
end

# TV AI, mode ClipGallery -
function _assert_endpoint(model::MyGdeltTelevisionAIClipGalleryEndpointModel)::MyGdeltTelevisionAIClipGalleryEndpointModel

    name = "MyGdeltTelevisionAIClipGalleryEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the size and the order of the list -
    _assert_between(model.maxrecords, 1, 3000, "maxrecords", name);
    _assert_one_of(model.sort, _GDELT_DATE_SORTS, "sort", name);

    return model;
end

# TV AI, mode ShowChart -
function _assert_endpoint(model::MyGdeltTelevisionAIShowChartEndpointModel)::MyGdeltTelevisionAIShowChartEndpointModel

    name = "MyGdeltTelevisionAIShowChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode StationChart -
function _assert_endpoint(model::MyGdeltTelevisionAIStationChartEndpointModel)::MyGdeltTelevisionAIStationChartEndpointModel

    name = "MyGdeltTelevisionAIStationChartEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode StationDetails -
function _assert_endpoint(model::MyGdeltTelevisionAIStationDetailsEndpointModel)::MyGdeltTelevisionAIStationDetailsEndpointModel

    return model;
end

# TV AI, mode TimelineVol -
function _assert_endpoint(model::MyGdeltTelevisionAITimelineVolumeEndpointModel)::MyGdeltTelevisionAITimelineVolumeEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode TimelineVolHeatmap -
function _assert_endpoint(model::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel)::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode TimelineVolStream -
function _assert_endpoint(model::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel)::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeStreamEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode TimelineVolNorm -
function _assert_endpoint(model::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel)::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    # the series, the time step, and the time zone -
    _assert_one_of(model.datacomb, _GDELT_TV_COMBINATIONS, "datacomb", name);
    _assert_one_of(model.dateres, _GDELT_TV_RESOLUTIONS, "dateres", name);
    _assert_between(model.timelinesmooth, 1, 30, "timelinesmooth", name);
    _assert_one_of(model.timezoneadj, _GDELT_TV_TIMEZONES, "timezoneadj", name);

    return model;
end

# TV AI, mode VisualEntityDetails -
function _assert_endpoint(model::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel)::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel

    name = "MyGdeltTelevisionAIVisualEntityDetailsEndpointModel";
    _assert_built(model, name);

    # the size of the list -
    _assert_at_least(model.maxrecords, 1, "maxrecords", name);

    return model;
end

# TV AI, mode WordCloudAsr -
function _assert_endpoint(model::MyGdeltTelevisionAIWordCloudAsrEndpointModel)::MyGdeltTelevisionAIWordCloudAsrEndpointModel

    name = "MyGdeltTelevisionAIWordCloudAsrEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# TV AI, mode WordCloudCap -
function _assert_endpoint(model::MyGdeltTelevisionAIWordCloudCapEndpointModel)::MyGdeltTelevisionAIWordCloudCapEndpointModel

    name = "MyGdeltTelevisionAIWordCloudCapEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# TV AI, mode WordCloudCapNLP -
function _assert_endpoint(model::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel)::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel

    name = "MyGdeltTelevisionAIWordCloudCapNlpEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# TV AI, mode WordCloudOCR -
function _assert_endpoint(model::MyGdeltTelevisionAIWordCloudOcrEndpointModel)::MyGdeltTelevisionAIWordCloudOcrEndpointModel

    name = "MyGdeltTelevisionAIWordCloudOcrEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# TV AI, mode WordCloudVisual -
function _assert_endpoint(model::MyGdeltTelevisionAIWordCloudVisualEndpointModel)::MyGdeltTelevisionAIWordCloudVisualEndpointModel

    name = "MyGdeltTelevisionAIWordCloudVisualEndpointModel";
    _assert_built(model, name);

    # the search query: not blank -
    _assert_text(model.query, "query", name);

    # the search window: a timespan, or a start and an end -
    _assert_timespan(model.timespan, _GDELT_TV_TIMESPAN_UNITS, "timespan", name);
    _assert_stamp(model.startdatetime, "startdatetime", name);
    _assert_stamp(model.enddatetime, "enddatetime", name);
    _assert_window(model.timespan, model.startdatetime, model.enddatetime, name);

    return model;
end

# GKG GeoJSON 1.0 -
function _assert_endpoint(model::MyGdeltGkgGeoJsonEndpointModel)::MyGdeltGkgGeoJsonEndpointModel

    name = "MyGdeltGkgGeoJsonEndpointModel";
    _assert_built(model, name);

    # the search terms: not blank -
    _assert_text(model.query, "query", name);

    # the search window, in minutes -
    _assert_between(model.timespan, 15, 1440, "timespan", name);

    # the kind, the fields, and the number of the records -
    _assert_between(model.outputtype, 1, 2, "outputtype", name);
    _assert_listed(model.outputfields, _GDELT_GEOJSON_FIELDS, "outputfields", name);
    _assert_text(model.gcamvar, "gcamvar", name);
    _assert_between(model.maxrows, 1, 250000, "maxrows", name);

    return model;
end

# === THE CHECKS OF EACH MODEL ABOVE HERE ==================================== #

# --- PRIVATE METHODS ABOVE HERE ------------------------------------------------------------------------------- #

# --- PUBLIC METHODS BELOW HERE -------------------------------------------------------------------------------- #

# === DOC 2.0 BELOW HERE ===================================================== #
"""
    build(model::Type{MyGdeltDocArticleListEndpointModel}, data::NamedTuple) -> MyGdeltDocArticleListEndpointModel

Build the endpoint model for the `ArtList` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the list of the news articles that match a query.

### Arguments
- `model::Type{MyGdeltDocArticleListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of articles to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocArticleListEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 100));
```
"""
function build(model::Type{MyGdeltDocArticleListEndpointModel}, data::NamedTuple)::MyGdeltDocArticleListEndpointModel

    name = "MyGdeltDocArticleListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocArticleListEndpointModel) -> String

Build the URL string for the `ArtList` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns the list of the news articles that match the query, as JSON.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocArticleListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=artlist&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocArticleListEndpointModel, (query = "inflation", timespan = "1d"));
request_url = url(client, model);
articles = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocArticleListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "artlist");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocImageCollageEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageEndpointModel

Build the endpoint model for the `ImageCollage` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images of the articles that match a query, for the images that the GDELT Visual Global Knowledge Graph (VGKG) processed, one row per image.

### Arguments
- `model::Type{MyGdeltDocImageCollageEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageEndpointModel

    name = "MyGdeltDocImageCollageEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocImageCollageEndpointModel) -> String

Build the URL string for the `ImageCollage` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images of the articles that match a query, for the images that the GDELT Visual Global Knowledge Graph (VGKG) processed, one row per image.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollage&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollage");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocImageCollageInfoEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageInfoEndpointModel

Build the endpoint model for the `ImageCollageInfo` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images of the `ImageCollage` mode, and for each image how often the image was seen on the web and the web pages that showed the image.

### Arguments
- `model::Type{MyGdeltDocImageCollageInfoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageInfoEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageInfoEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageInfoEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageInfoEndpointModel

    name = "MyGdeltDocImageCollageInfoEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocImageCollageInfoEndpointModel) -> String

Build the URL string for the `ImageCollageInfo` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images of the `ImageCollage` mode, and for each image how often the image was seen on the web and the web pages that showed the image.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageInfoEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollageinfo&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageInfoEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageInfoEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollageinfo");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocImageCollageShareEndpointModel}, data::NamedTuple) -> MyGdeltDocImageCollageShareEndpointModel

Build the endpoint model for the `ImageCollageShare` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the images that the articles that match a query name for social media, one row per image, with the address of the article.

### Arguments
- `model::Type{MyGdeltDocImageCollageShareEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of images to return, between `1` and `250`.
    - `sort::String` (optional): `"datedesc"`, `"dateasc"`, `"tonedesc"`, `"toneasc"`, or `"hybridrel"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocImageCollageShareEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocImageCollageShareEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltDocImageCollageShareEndpointModel}, data::NamedTuple)::MyGdeltDocImageCollageShareEndpointModel

    name = "MyGdeltDocImageCollageShareEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocImageCollageShareEndpointModel) -> String

Build the URL string for the `ImageCollageShare` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the images that the articles that match a query name for social media, one row per image, with the address of the article.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocImageCollageShareEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=imagecollageshare&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocImageCollageShareEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocImageCollageShareEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "imagecollageshare");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeEndpointModel

Build the endpoint model for the `TimelineVol` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, as a percent of all the coverage that GDELT monitored in each time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeEndpointModel

    name = "MyGdeltDocTimelineVolumeEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeEndpointModel) -> String

Build the URL string for the `TimelineVol` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, as a percent of all the coverage that GDELT monitored in each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevol&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevol");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeRawEndpointModel

Build the endpoint model for the `TimelineVolRaw` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the number of articles that match a query in each time step, with the number of all the articles that GDELT monitored in that time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeRawEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeRawEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeRawEndpointModel

    name = "MyGdeltDocTimelineVolumeRawEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeRawEndpointModel) -> String

Build the URL string for the `TimelineVolRaw` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the number of articles that match a query in each time step, with the number of all the articles that GDELT monitored in that time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeRawEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevolraw&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeRawEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeRawEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolraw");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineVolumeInfoEndpointModel

Build the endpoint model for the `TimelineVolInfo` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume timeline of the `TimelineVol` mode, with the most relevant articles of each time step.

### Arguments
- `model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineVolumeInfoEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineVolumeInfoEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineVolumeInfoEndpointModel

    name = "MyGdeltDocTimelineVolumeInfoEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineVolumeInfoEndpointModel) -> String

Build the URL string for the `TimelineVolInfo` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume timeline of the `TimelineVol` mode, with the most relevant articles of each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineVolumeInfoEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinevolinfo&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineVolumeInfoEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineVolumeInfoEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolinfo");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineToneEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineToneEndpointModel

Build the endpoint model for the `TimelineTone` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the average tone of the news coverage that matches a query over time.

### Arguments
- `model::Type{MyGdeltDocTimelineToneEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineToneEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineToneEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineToneEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineToneEndpointModel

    name = "MyGdeltDocTimelineToneEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineToneEndpointModel) -> String

Build the URL string for the `TimelineTone` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the average tone of the news coverage that matches a query over time.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineToneEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinetone&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineToneEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineToneEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinetone");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineLanguageEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineLanguageEndpointModel

Build the endpoint model for the `TimelineLang` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each language of the coverage.

### Arguments
- `model::Type{MyGdeltDocTimelineLanguageEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineLanguageEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineLanguageEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineLanguageEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineLanguageEndpointModel

    name = "MyGdeltDocTimelineLanguageEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineLanguageEndpointModel) -> String

Build the URL string for the `TimelineLang` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, with one series for each language of the coverage.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineLanguageEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinelang&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineLanguageEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineLanguageEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinelang");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, data::NamedTuple) -> MyGdeltDocTimelineSourceCountryEndpointModel

Build the endpoint model for the `TimelineSourceCountry` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the volume of the news coverage that matches a query over time, with one series for each country of the outlets.

### Arguments
- `model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocTimelineSourceCountryEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocTimelineSourceCountryEndpointModel, (query = "inflation", timespan = "1w"));
```
"""
function build(model::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, data::NamedTuple)::MyGdeltDocTimelineSourceCountryEndpointModel

    name = "MyGdeltDocTimelineSourceCountryEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocTimelineSourceCountryEndpointModel) -> String

Build the URL string for the `TimelineSourceCountry` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the volume of the news coverage that matches a query over time, with one series for each country of the outlets.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocTimelineSourceCountryEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=timelinesourcecountry&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocTimelineSourceCountryEndpointModel, (query = "inflation", timespan = "1w"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocTimelineSourceCountryEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinesourcecountry");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocToneChartEndpointModel}, data::NamedTuple) -> MyGdeltDocToneChartEndpointModel

Build the endpoint model for the `ToneChart` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns a histogram of the tone of the articles that match a query: the number of articles in each tone bin, with the top articles of each bin.

### Arguments
- `model::Type{MyGdeltDocToneChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocToneChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocToneChartEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocToneChartEndpointModel}, data::NamedTuple)::MyGdeltDocToneChartEndpointModel

    name = "MyGdeltDocToneChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocToneChartEndpointModel) -> String

Build the URL string for the `ToneChart` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, a histogram of the tone of the articles that match a query: the number of articles in each tone bin, with the top articles of each bin.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocToneChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=tonechart&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocToneChartEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocToneChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "tonechart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, data::NamedTuple) -> MyGdeltDocWordCloudImageTagsEndpointModel

Build the endpoint model for the `WordCloudImageTags` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the tags that the GDELT Visual Global Knowledge Graph (VGKG) gave most often to the images of the articles that match a query.

### Arguments
- `model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocWordCloudImageTagsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocWordCloudImageTagsEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, data::NamedTuple)::MyGdeltDocWordCloudImageTagsEndpointModel

    name = "MyGdeltDocWordCloudImageTagsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocWordCloudImageTagsEndpointModel) -> String

Build the URL string for the `WordCloudImageTags` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the tags that the GDELT Visual Global Knowledge Graph (VGKG) gave most often to the images of the articles that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocWordCloudImageTagsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=wordcloudimagetags&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocWordCloudImageTagsEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocWordCloudImageTagsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudimagetags");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, data::NamedTuple) -> MyGdeltDocWordCloudImageWebTagsEndpointModel

Build the endpoint model for the `WordCloudImageWebTags` mode of the GDELT DOC 2.0 API from `data`, and check every value.
This endpoint returns the tags that web pages gave most often to the images of the articles that match a query.

### Arguments
- `model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltDocWordCloudImageWebTagsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltDocWordCloudImageWebTagsEndpointModel, (query = "inflation", timespan = "1d"));
```
"""
function build(model::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, data::NamedTuple)::MyGdeltDocWordCloudImageWebTagsEndpointModel

    name = "MyGdeltDocWordCloudImageWebTagsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltDocWordCloudImageWebTagsEndpointModel) -> String

Build the URL string for the `WordCloudImageWebTags` mode of the GDELT DOC 2.0 API.
An HTTP GET call to this URL returns, as JSON, the tags that web pages gave most often to the images of the articles that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltDocWordCloudImageWebTagsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/doc/doc?query=inflation&mode=wordcloudimagewebtags&format=json&timespan=1d"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltDocWordCloudImageWebTagsEndpointModel, (query = "inflation", timespan = "1d"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltDocWordCloudImageWebTagsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudimagewebtags");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);

    return client.api_base_url * _GDELT_DOC_PATH * _query_string(options);
end

# === DOC 2.0 ABOVE HERE ===================================================== #

# === CONTEXT 2.0 BELOW HERE ================================================= #
"""
    build(model::Type{MyGdeltContextArticleListEndpointModel}, data::NamedTuple) -> MyGdeltContextArticleListEndpointModel

Build the endpoint model for the `ArtList` mode of the GDELT Context 2.0 API from `data`, and check every value.
This endpoint returns the news articles that hold a sentence that matches a query, one row per article, with one matching sentence of the article and the text around that sentence. GDELT returns at most one sentence per article.

### Arguments
- `model::Type{MyGdeltContextArticleListEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"1d"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `maxrecords::Int64` (optional): the largest number of sentences to return, between `1` and `200`.
    - `isquote::Bool` (optional): The value `true` returns only the sentences that hold a quotation mark.
    - `searchlang::String` (optional): the language to search in, as a language code of GDELT's list of supported languages.
    - `sort::String` (optional): `"datedesc"` or `"dateasc"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltContextArticleListEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltContextArticleListEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltContextArticleListEndpointModel}, data::NamedTuple)::MyGdeltContextArticleListEndpointModel

    name = "MyGdeltContextArticleListEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.isquote = _optional_value(data, :isquote, Bool, name);
    endpoint.searchlang = _optional_value(data, :searchlang, String, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltContextArticleListEndpointModel) -> String

Build the URL string for the `ArtList` mode of the GDELT Context 2.0 API.
An HTTP GET call to this URL returns, as JSON, the news articles that hold a sentence that matches a query, one row per article, with one matching sentence of the article and the text around that sentence. GDELT returns at most one sentence per article.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltContextArticleListEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/context/context?query=inflation&mode=artlist&format=json&timespan=1d&maxrecords=50"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltContextArticleListEndpointModel, (query = "inflation", timespan = "1d", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltContextArticleListEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "artlist");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_flag!(options, "isquote", model.isquote, "1");
    _add_option!(options, "searchlang", model.searchlang);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_CONTEXT_PATH * _query_string(options);
end

# === CONTEXT 2.0 ABOVE HERE ================================================= #

# === TV 2.0 BELOW HERE ====================================================== #
"""
    build(model::Type{MyGdeltTelevisionClipGalleryEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionClipGalleryEndpointModel

Build the endpoint model for the `ClipGallery` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the clips that match a query best, one row per clip, with the show, the station, the time the clip aired, the text of the clip, and the address of the clip at the Internet Archive.

### Arguments
- `model::Type{MyGdeltTelevisionClipGalleryEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `maxrecords::Int64` (optional): the largest number of clips to return, between `1` and `3000`.
    - `sort::String` (optional): `"datedesc"` or `"dateasc"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionClipGalleryEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionClipGalleryEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltTelevisionClipGalleryEndpointModel}, data::NamedTuple)::MyGdeltTelevisionClipGalleryEndpointModel

    name = "MyGdeltTelevisionClipGalleryEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionClipGalleryEndpointModel) -> String

Build the URL string for the `ClipGallery` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the clips that match a query best, one row per clip, with the show, the station, the time the clip aired, the text of the clip, and the address of the clip at the Internet Archive.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionClipGalleryEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=clipgallery&format=json&startdatetime=20240901000000&enddatetime=20240908000000&maxrecords=50"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionClipGalleryEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionClipGalleryEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "clipgallery");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionShowChartEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionShowChartEndpointModel

Build the endpoint model for the `ShowChart` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the share of each television show in the clips that match a query, in percent, for the shows with the most matching clips.

### Arguments
- `model::Type{MyGdeltTelevisionShowChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionShowChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionShowChartEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionShowChartEndpointModel}, data::NamedTuple)::MyGdeltTelevisionShowChartEndpointModel

    name = "MyGdeltTelevisionShowChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionShowChartEndpointModel) -> String

Build the URL string for the `ShowChart` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the share of each television show in the clips that match a query, in percent, for the shows with the most matching clips.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionShowChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=showchart&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionShowChartEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionShowChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "showchart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionStationChartEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionStationChartEndpointModel

Build the endpoint model for the `StationChart` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns how much of the airtime of each station of a query matches the query over the search window.

### Arguments
- `model::Type{MyGdeltTelevisionStationChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionStationChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionStationChartEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionStationChartEndpointModel}, data::NamedTuple)::MyGdeltTelevisionStationChartEndpointModel

    name = "MyGdeltTelevisionStationChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionStationChartEndpointModel) -> String

Build the URL string for the `StationChart` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, how much of the airtime of each station of a query matches the query over the search window.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionStationChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=stationchart&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionStationChartEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionStationChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "stationchart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionStationDetailsEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionStationDetailsEndpointModel

Build the endpoint model for the `StationDetails` mode of the GDELT TV 2.0 API.
This endpoint returns the television stations that the TV 2.0 API searches, one row per station, with the first and the last day of the broadcasts that the archive holds of the station.

### Arguments
- `model::Type{MyGdeltTelevisionStationDetailsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltTelevisionStationDetailsEndpointModel)`.

### Returns
- `MyGdeltTelevisionStationDetailsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltTelevisionStationDetailsEndpointModel);
```
"""
function build(model::Type{MyGdeltTelevisionStationDetailsEndpointModel}, data::NamedTuple)::MyGdeltTelevisionStationDetailsEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltTelevisionStationDetailsEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionStationDetailsEndpointModel) -> String

Build the URL string for the `StationDetails` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the television stations that the TV 2.0 API searches, one row per station, with the first and the last day of the broadcasts that the archive holds of the station.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionStationDetailsEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://api.gdeltproject.org/api/v2/tv/tv?mode=stationdetails&format=json"`.

### Example
```julia
client = GdeltClient();
table = api(client, build(MyGdeltTelevisionStationDetailsEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionStationDetailsEndpointModel)::String

    return client.api_base_url * _GDELT_TV_PATH * _query_string(_mode_options("stationdetails"));
end

"""
    build(model::Type{MyGdeltTelevisionTimelineVolumeEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionTimelineVolumeEndpointModel

Build the endpoint model for the `TimelineVol` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns how much of the airtime of each station of a query matches the query over time.

### Arguments
- `model::Type{MyGdeltTelevisionTimelineVolumeEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionTimelineVolumeEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionTimelineVolumeEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionTimelineVolumeEndpointModel}, data::NamedTuple)::MyGdeltTelevisionTimelineVolumeEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeEndpointModel) -> String

Build the URL string for the `TimelineVol` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, how much of the airtime of each station of a query matches the query over time.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionTimelineVolumeEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=timelinevol&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionTimelineVolumeEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevol");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel

Build the endpoint model for the `TimelineVolHeatmap` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the airtime that matches a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Arguments
- `model::Type{MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel}, data::NamedTuple)::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel) -> String

Build the URL string for the `TimelineVolHeatmap` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the airtime that matches a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=timelinevolheatmap&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolheatmap");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionTimelineVolumeStreamEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionTimelineVolumeStreamEndpointModel

Build the endpoint model for the `TimelineVolStream` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the timeline of the `TimelineVol` mode.

### Arguments
- `model::Type{MyGdeltTelevisionTimelineVolumeStreamEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionTimelineVolumeStreamEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionTimelineVolumeStreamEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionTimelineVolumeStreamEndpointModel}, data::NamedTuple)::MyGdeltTelevisionTimelineVolumeStreamEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeStreamEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeStreamEndpointModel) -> String

Build the URL string for the `TimelineVolStream` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the timeline of the `TimelineVol` mode.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionTimelineVolumeStreamEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=timelinevolstream&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionTimelineVolumeStreamEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeStreamEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolstream");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel

Build the endpoint model for the `TimelineVolNorm` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the number of clips that the archive holds of each station of a query in each time step.

### Arguments
- `model::Type{MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `datanorm::String` (optional): `"perc"` or `"raw"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel}, data::NamedTuple)::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel

    name = "MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.datanorm = _optional_value(data, :datanorm, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel) -> String

Build the URL string for the `TimelineVolNorm` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the number of clips that the archive holds of each station of a query in each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=timelinevolnorm&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolnorm");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "datanorm", model.datanorm);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionTrendingTopicsEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionTrendingTopicsEndpointModel

Build the endpoint model for the `TrendingTopics` mode of the GDELT TV 2.0 API.
This endpoint returns the topics and the phrases that are trending on television news, overall and for each national station.

### Arguments
- `model::Type{MyGdeltTelevisionTrendingTopicsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltTelevisionTrendingTopicsEndpointModel)`.

### Returns
- `MyGdeltTelevisionTrendingTopicsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltTelevisionTrendingTopicsEndpointModel);
```
"""
function build(model::Type{MyGdeltTelevisionTrendingTopicsEndpointModel}, data::NamedTuple)::MyGdeltTelevisionTrendingTopicsEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltTelevisionTrendingTopicsEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionTrendingTopicsEndpointModel) -> String

Build the URL string for the `TrendingTopics` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the topics and the phrases that are trending on television news, overall and for each national station.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionTrendingTopicsEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://api.gdeltproject.org/api/v2/tv/tv?mode=trendingtopics&format=json"`.

### Example
```julia
client = GdeltClient();
table = api(client, build(MyGdeltTelevisionTrendingTopicsEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionTrendingTopicsEndpointModel)::String

    return client.api_base_url * _GDELT_TV_PATH * _query_string(_mode_options("trendingtopics"));
end

"""
    build(model::Type{MyGdeltTelevisionWordCloudEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionWordCloudEndpointModel

Build the endpoint model for the `WordCloud` mode of the GDELT TV 2.0 API from `data`, and check every value.
This endpoint returns the words that the clips that match a query best say most often.

### Arguments
- `model::Type{MyGdeltTelevisionWordCloudEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"inflation station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionWordCloudEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionWordCloudEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionWordCloudEndpointModel}, data::NamedTuple)::MyGdeltTelevisionWordCloudEndpointModel

    name = "MyGdeltTelevisionWordCloudEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionWordCloudEndpointModel) -> String

Build the URL string for the `WordCloud` mode of the GDELT TV 2.0 API.
An HTTP GET call to this URL returns, as JSON, the words that the clips that match a query best say most often.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionWordCloudEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tv/tv?query=inflation%20station%3ACNN&mode=wordcloud&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionWordCloudEndpointModel, (query = "inflation station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionWordCloudEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloud");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TV_PATH * _query_string(options);
end

# === TV 2.0 ABOVE HERE ====================================================== #

# === TV AI BELOW HERE ======================================================= #
"""
    build(model::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel

Build the endpoint model for the `CapNlpEntityDetails` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the entities that the `capnlp:` operator of a TV AI query searches for, one row per entity, most frequent entity first.

### Arguments
- `model::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `maxrecords::Int64` (optional): the largest number of entities to return, `1` or more.

  A key that is left out is left out of the request. The call `build(MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel)` builds a model with no `maxrecords`.

### Returns
- `MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key other than `maxrecords`, or when `maxrecords` is not a whole number of `1` or more.

### Example
```julia
model = build(MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, (maxrecords = 100,));
```
"""
function build(model::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel

    name = "MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel) -> String

Build the URL string for the `CapNlpEntityDetails` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the entities that the `capnlp:` operator of a TV AI query searches for, one row per entity, most frequent entity first.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?mode=capnlpentitydetails&format=json&maxrecords=100"`.
  A model with no `maxrecords` leaves the parameter out of the query string.

### Throws
- `ArgumentError`: when `maxrecords` holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel, (maxrecords = 100,));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the mode and the format, then the size of the list when it is set -
    options = _mode_options("capnlpentitydetails");
    _add_option!(options, "maxrecords", model.maxrecords);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIClipGalleryEndpointModel

Build the endpoint model for the `ClipGallery` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the seconds of airtime that match a query best, one row per second, with the show, the station, the time, and what the closed captions, the machine transcript, the text on the screen, and the labels of the picture hold for that second.

### Arguments
- `model::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `maxrecords::Int64` (optional): the largest number of seconds of airtime to return, between `1` and `3000`.
    - `sort::String` (optional): `"datedesc"` or `"dateasc"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIClipGalleryEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIClipGalleryEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 50));
```
"""
function build(model::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIClipGalleryEndpointModel

    name = "MyGdeltTelevisionAIClipGalleryEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);
    endpoint.sort = _optional_value(data, :sort, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIClipGalleryEndpointModel) -> String

Build the URL string for the `ClipGallery` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the seconds of airtime that match a query best, one row per second, with the show, the station, the time, and what the closed captions, the machine transcript, the text on the screen, and the labels of the picture hold for that second.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIClipGalleryEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=clipgallery&format=json&startdatetime=20240901000000&enddatetime=20240908000000&maxrecords=50"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIClipGalleryEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000", maxrecords = 50));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIClipGalleryEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "clipgallery");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "maxrecords", model.maxrecords);
    _add_option!(options, "sort", model.sort);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIShowChartEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIShowChartEndpointModel

Build the endpoint model for the `ShowChart` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the share of each television show in the seconds of airtime that match a query, in percent, for the shows with the most matching seconds.

### Arguments
- `model::Type{MyGdeltTelevisionAIShowChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIShowChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIShowChartEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIShowChartEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIShowChartEndpointModel

    name = "MyGdeltTelevisionAIShowChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIShowChartEndpointModel) -> String

Build the URL string for the `ShowChart` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the share of each television show in the seconds of airtime that match a query, in percent, for the shows with the most matching seconds.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIShowChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=showchart&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIShowChartEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIShowChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "showchart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIStationChartEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIStationChartEndpointModel

Build the endpoint model for the `StationChart` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the number of seconds of airtime of each station of a query that match the query over the search window.

### Arguments
- `model::Type{MyGdeltTelevisionAIStationChartEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIStationChartEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIStationChartEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIStationChartEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIStationChartEndpointModel

    name = "MyGdeltTelevisionAIStationChartEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIStationChartEndpointModel) -> String

Build the URL string for the `StationChart` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the number of seconds of airtime of each station of a query that match the query over the search window.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIStationChartEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=stationchart&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIStationChartEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIStationChartEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "stationchart");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIStationDetailsEndpointModel

Build the endpoint model for the `StationDetails` mode of the GDELT TV AI API.
This endpoint returns the television stations that the TV AI API searches, one row per station.

### Arguments
- `model::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request. The model takes no keys, so pass `NamedTuple()`, or call `build(MyGdeltTelevisionAIStationDetailsEndpointModel)`.

### Returns
- `MyGdeltTelevisionAIStationDetailsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key.

### Example
```julia
model = build(MyGdeltTelevisionAIStationDetailsEndpointModel);
```
"""
function build(model::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIStationDetailsEndpointModel

    # refuse a key: this endpoint has none -
    _assert_keys(data, model, "MyGdeltTelevisionAIStationDetailsEndpointModel");

    return _assert_endpoint(model());
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIStationDetailsEndpointModel) -> String

Build the URL string for the `StationDetails` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the television stations that the TV AI API searches, one row per station.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIStationDetailsEndpointModel`: the endpoint model.

### Returns
- `String`: the complete URL string, `"https://api.gdeltproject.org/api/v2/tvai/tvai?mode=stationdetails&format=json"`.

### Example
```julia
client = GdeltClient();
table = api(client, build(MyGdeltTelevisionAIStationDetailsEndpointModel));
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIStationDetailsEndpointModel)::String

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(_mode_options("stationdetails"));
end

"""
    build(model::Type{MyGdeltTelevisionAITimelineVolumeEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAITimelineVolumeEndpointModel

Build the endpoint model for the `TimelineVol` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the number of seconds of airtime that match a query over time.

### Arguments
- `model::Type{MyGdeltTelevisionAITimelineVolumeEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAITimelineVolumeEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAITimelineVolumeEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAITimelineVolumeEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAITimelineVolumeEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeEndpointModel) -> String

Build the URL string for the `TimelineVol` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the number of seconds of airtime that match a query over time.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAITimelineVolumeEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=timelinevol&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAITimelineVolumeEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevol");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel

Build the endpoint model for the `TimelineVolHeatmap` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the seconds of airtime that match a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Arguments
- `model::Type{MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel) -> String

Build the URL string for the `TimelineVolHeatmap` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the seconds of airtime that match a query in each hour of each day of the search window, in one series that GDELT names `heatmap`.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=timelinevolheatmap&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolheatmap");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAITimelineVolumeStreamEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAITimelineVolumeStreamEndpointModel

Build the endpoint model for the `TimelineVolStream` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the timeline of the `TimelineVol` mode.

### Arguments
- `model::Type{MyGdeltTelevisionAITimelineVolumeStreamEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAITimelineVolumeStreamEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAITimelineVolumeStreamEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAITimelineVolumeStreamEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeStreamEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel) -> String

Build the URL string for the `TimelineVolStream` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the timeline of the `TimelineVol` mode.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=timelinevolstream&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAITimelineVolumeStreamEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolstream");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel

Build the endpoint model for the `TimelineVolNorm` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the seconds of airtime that GDELT analyzed of each station of a query in each time step.

### Arguments
- `model::Type{MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.
    - `datacomb::String` (optional): `"combined"` or `"sep"`.
    - `dateres::String` (optional): `"hour"`, `"day"`, `"week"`, `"month"`, or `"year"`.
    - `timelinesmooth::Int64` (optional): the number of time steps of the moving average that smooths the timeline, between `1` and `30`.
    - `timezoneadj::String` (optional): an offset from UTC, e.g. `"-05:00"`.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a value is outside the range or the list given for its key, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel

    name = "MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);
    endpoint.datacomb = _optional_value(data, :datacomb, String, name);
    endpoint.dateres = _optional_value(data, :dateres, String, name);
    endpoint.timelinesmooth = _optional_value(data, :timelinesmooth, Int64, name);
    endpoint.timezoneadj = _optional_value(data, :timezoneadj, String, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel) -> String

Build the URL string for the `TimelineVolNorm` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the seconds of airtime that GDELT analyzed of each station of a query in each time step.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=timelinevolnorm&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "timelinevolnorm");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");
    _add_option!(options, "datacomb", model.datacomb);
    _add_option!(options, "dateres", model.dateres);
    _add_option!(options, "timelinesmooth", model.timelinesmooth);
    _add_option!(options, "timezoneadj", model.timezoneadj);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIVisualEntityDetailsEndpointModel

Build the endpoint model for the `VisualEntityDetails` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the labels that the `visual:` operator of a TV AI query searches for, one row per label, most frequent label first.

### Arguments
- `model::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `maxrecords::Int64` (optional): the largest number of labels to return, `1` or more.

  A key that is left out is left out of the request. The call `build(MyGdeltTelevisionAIVisualEntityDetailsEndpointModel)` builds a model with no `maxrecords`.

### Returns
- `MyGdeltTelevisionAIVisualEntityDetailsEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key other than `maxrecords`, or when `maxrecords` is not a whole number of `1` or more.

### Example
```julia
model = build(MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, (maxrecords = 100,));
```
"""
function build(model::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel

    name = "MyGdeltTelevisionAIVisualEntityDetailsEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.maxrecords = _optional_value(data, :maxrecords, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel) -> String

Build the URL string for the `VisualEntityDetails` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the labels that the `visual:` operator of a TV AI query searches for, one row per label, most frequent label first.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?mode=visualentitydetails&format=json&maxrecords=100"`.
  A model with no `maxrecords` leaves the parameter out of the query string.

### Throws
- `ArgumentError`: when `maxrecords` holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIVisualEntityDetailsEndpointModel, (maxrecords = 100,));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the mode and the format, then the size of the list when it is set -
    options = _mode_options("visualentitydetails");
    _add_option!(options, "maxrecords", model.maxrecords);

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIWordCloudAsrEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIWordCloudAsrEndpointModel

Build the endpoint model for the `WordCloudAsr` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the words that appear most often in the machine transcript of the seconds of airtime that match a query.

### Arguments
- `model::Type{MyGdeltTelevisionAIWordCloudAsrEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIWordCloudAsrEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIWordCloudAsrEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIWordCloudAsrEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIWordCloudAsrEndpointModel

    name = "MyGdeltTelevisionAIWordCloudAsrEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudAsrEndpointModel) -> String

Build the URL string for the `WordCloudAsr` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the words that appear most often in the machine transcript of the seconds of airtime that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIWordCloudAsrEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=wordcloudasr&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIWordCloudAsrEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudAsrEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudasr");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIWordCloudCapEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIWordCloudCapEndpointModel

Build the endpoint model for the `WordCloudCap` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the words that appear most often in the closed captions of the seconds of airtime that match a query.

### Arguments
- `model::Type{MyGdeltTelevisionAIWordCloudCapEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIWordCloudCapEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIWordCloudCapEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIWordCloudCapEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIWordCloudCapEndpointModel

    name = "MyGdeltTelevisionAIWordCloudCapEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudCapEndpointModel) -> String

Build the URL string for the `WordCloudCap` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the words that appear most often in the closed captions of the seconds of airtime that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIWordCloudCapEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=wordcloudcap&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIWordCloudCapEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudCapEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudcap");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIWordCloudCapNlpEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIWordCloudCapNlpEndpointModel

Build the endpoint model for the `WordCloudCapNLP` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the entities that appear most often in the closed captions of the seconds of airtime that match a query.

### Arguments
- `model::Type{MyGdeltTelevisionAIWordCloudCapNlpEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIWordCloudCapNlpEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIWordCloudCapNlpEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIWordCloudCapNlpEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel

    name = "MyGdeltTelevisionAIWordCloudCapNlpEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel) -> String

Build the URL string for the `WordCloudCapNLP` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the entities that appear most often in the closed captions of the seconds of airtime that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=wordcloudcapnlp&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIWordCloudCapNlpEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudcapnlp");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIWordCloudOcrEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIWordCloudOcrEndpointModel

Build the endpoint model for the `WordCloudOCR` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the words that appear most often in the text on the screen during the seconds of airtime that match a query.

### Arguments
- `model::Type{MyGdeltTelevisionAIWordCloudOcrEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIWordCloudOcrEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIWordCloudOcrEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIWordCloudOcrEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIWordCloudOcrEndpointModel

    name = "MyGdeltTelevisionAIWordCloudOcrEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudOcrEndpointModel) -> String

Build the URL string for the `WordCloudOCR` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the words that appear most often in the text on the screen during the seconds of airtime that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIWordCloudOcrEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=wordcloudocr&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIWordCloudOcrEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudOcrEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudocr");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

"""
    build(model::Type{MyGdeltTelevisionAIWordCloudVisualEndpointModel}, data::NamedTuple) -> MyGdeltTelevisionAIWordCloudVisualEndpointModel

Build the endpoint model for the `WordCloudVisual` mode of the GDELT TV AI API from `data`, and check every value.
This endpoint returns the labels that the picture has most often during the seconds of airtime that match a query.

### Arguments
- `model::Type{MyGdeltTelevisionAIWordCloudVisualEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (required): the search query, e.g. `"ocr:\\"inflation\\" station:CNN"`.
    - `timespan::String` (optional): how far back from now to search, e.g. `"3y"`.
    - `startdatetime::String` (optional): the start of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `enddatetime::String` (optional): the end of the search window, as 14 digits `yyyymmddHHMMSS` in UTC.
    - `last24::Bool` (optional): The value `true` includes the broadcasts of the last 24 hours.

  A key that is left out is left out of the request.

### Returns
- `MyGdeltTelevisionAIWordCloudVisualEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when `query` is missing or blank, when a value is of the wrong type, when a `timespan` comes with a `startdatetime` or an `enddatetime`, or when the `enddatetime` is before the `startdatetime`.

### Example
```julia
model = build(MyGdeltTelevisionAIWordCloudVisualEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
```
"""
function build(model::Type{MyGdeltTelevisionAIWordCloudVisualEndpointModel}, data::NamedTuple)::MyGdeltTelevisionAIWordCloudVisualEndpointModel

    name = "MyGdeltTelevisionAIWordCloudVisualEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _required_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, String, name);
    endpoint.startdatetime = _optional_value(data, :startdatetime, String, name);
    endpoint.enddatetime = _optional_value(data, :enddatetime, String, name);
    endpoint.last24 = _optional_value(data, :last24, Bool, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudVisualEndpointModel) -> String

Build the URL string for the `WordCloudVisual` mode of the GDELT TV AI API.
An HTTP GET call to this URL returns, as JSON, the labels that the picture has most often during the seconds of airtime that match a query.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltTelevisionAIWordCloudVisualEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v2/tvai/tvai?query=ocr%3A%22inflation%22%20station%3ACNN&mode=wordcloudvisual&format=json&startdatetime=20240901000000&enddatetime=20240908000000"`.
  A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltTelevisionAIWordCloudVisualEndpointModel, (query = "ocr:\\"inflation\\" station:CNN", startdatetime = "20240901000000", enddatetime = "20240908000000"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltTelevisionAIWordCloudVisualEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # the query, the mode, and the format, then each field that is set -
    options = _query_options(model.query, "wordcloudvisual");
    _add_option!(options, "timespan", model.timespan);
    _add_option!(options, "startdatetime", model.startdatetime);
    _add_option!(options, "enddatetime", model.enddatetime);
    _add_flag!(options, "last24", model.last24, "yes");

    return client.api_base_url * _GDELT_TVAI_PATH * _query_string(options);
end

# === TV AI ABOVE HERE ======================================================= #

# === GKG GEOJSON 1.0 BELOW HERE ============================================= #
"""
    build(model::Type{MyGdeltGkgGeoJsonEndpointModel}, data::NamedTuple) -> MyGdeltGkgGeoJsonEndpointModel

Build the endpoint model for the GDELT GKG GeoJSON 1.0 API from `data`, and check every value.
This endpoint returns the locations that the news articles of the last 24 hours mention, with the coordinates of each location.

### Arguments
- `model::Type{MyGdeltGkgGeoJsonEndpointModel}`: the type of the model to build.
- `data::NamedTuple`: the data of the request, with the keys:
    - `query::String` (optional): the search terms, separated by commas, e.g. `"lang:Arabic,FOOD_SECURITY"`.
    - `timespan::Int64` (optional): how far back from now to search, in minutes, between `15` and `1440`.
    - `outputtype::Int64` (optional): the kind of record: `1` for one record per article and location, or `2` for one record per location and interval of 15 minutes.
    - `outputfields::String` (optional): the fields of each record, separated by commas, e.g. `"name,url,tone"`.
    - `gcamvar::String` (optional): a GCAM variable to report in place of the tone, e.g. `"c8.3"`.
    - `maxrows::Int64` (optional): the largest number of records to return, between `1` and `250000`.

  A key that is left out is left out of the request. The call
  `build(MyGdeltGkgGeoJsonEndpointModel)` builds a model with no keys, which
  asks for every location of the last 60 minutes.

### Returns
- `MyGdeltGkgGeoJsonEndpointModel`: the model, ready to pass to [`api`](@ref).

### Throws
- `ArgumentError`: when `data` holds a key that is not listed under Arguments, when a value is of the wrong type, when `query` or `gcamvar` is blank, when a number is outside the range given for its key, or when `outputfields` holds a field that the API does not have.

### Example
```julia
model = build(MyGdeltGkgGeoJsonEndpointModel, (query = "FOOD_SECURITY", timespan = 1440, outputfields = "name,url"));
```
"""
function build(model::Type{MyGdeltGkgGeoJsonEndpointModel}, data::NamedTuple)::MyGdeltGkgGeoJsonEndpointModel

    name = "MyGdeltGkgGeoJsonEndpointModel";

    # refuse a key that this endpoint does not have -
    _assert_keys(data, model, name);

    # build an empty model, and fill in its fields from the data -
    endpoint = model();
    endpoint.query = _optional_value(data, :query, String, name);
    endpoint.timespan = _optional_value(data, :timespan, Int64, name);
    endpoint.outputtype = _optional_value(data, :outputtype, Int64, name);
    endpoint.outputfields = _optional_value(data, :outputfields, String, name);
    endpoint.gcamvar = _optional_value(data, :gcamvar, String, name);
    endpoint.maxrows = _optional_value(data, :maxrows, Int64, name);

    # check the values, and return the model -
    return _assert_endpoint(endpoint);
end

"""
    url(client::GdeltClient, model::MyGdeltGkgGeoJsonEndpointModel) -> String

Build the URL string for the GDELT GKG GeoJSON 1.0 API.
An HTTP GET call to this URL returns, as GeoJSON, the locations that the news articles of the last 24 hours mention.

### Arguments
- `client::GdeltClient`: the client, which holds the host of the query APIs.
- `model::MyGdeltGkgGeoJsonEndpointModel`: the endpoint model that holds the request parameters.

### Returns
- `String`: the complete URL string, e.g.
  `"https://api.gdeltproject.org/api/v1/gkg_geojson?QUERY=FOOD_SECURITY&TIMESPAN=1440&OUTPUTFIELDS=name,url"`.
  The names of the parameters are in capital letters, because GDELT reads no
  other form. A parameter the model leaves unset is left out of the query string.

### Throws
- `ArgumentError`: when the model was never built, or a field holds a value that the `build` method of the model refuses.

### Example
```julia
client = GdeltClient();
model = build(MyGdeltGkgGeoJsonEndpointModel, (query = "FOOD_SECURITY", timespan = 1440, outputfields = "name,url"));
table = api(client, model);
```
"""
function url(client::GdeltClient, model::MyGdeltGkgGeoJsonEndpointModel)::String

    # check the model again: a field can be changed after the build method checked it -
    _assert_endpoint(model);

    # Each parameter that is set, under its name in capital letters. A comma
    # separates the terms of QUERY and the fields of OUTPUTFIELDS, so those
    # commas are not percent-encoded -
    pieces = String[];
    if (isnothing(model.query) == false)
        push!(pieces, "QUERY=" * _escaped_list(model.query));
    end
    if (isnothing(model.timespan) == false)
        push!(pieces, "TIMESPAN=" * string(model.timespan));
    end
    if (isnothing(model.outputtype) == false)
        push!(pieces, "OUTPUTTYPE=" * string(model.outputtype));
    end
    if (isnothing(model.outputfields) == false)
        push!(pieces, "OUTPUTFIELDS=" * _escaped_list(model.outputfields));
    end
    if (isnothing(model.gcamvar) == false)
        push!(pieces, "GCAMVAR=" * HTTP.escapeuri(model.gcamvar));
    end
    if (isnothing(model.maxrows) == false)
        push!(pieces, "MAXROWS=" * string(model.maxrows));
    end

    # a model with no field set asks for the address alone -
    if (isempty(pieces) == true)
        return client.api_base_url * _GDELT_GEOJSON_PATH;
    end

    return client.api_base_url * _GDELT_GEOJSON_PATH * "?" * join(pieces, "&");
end

# === GKG GEOJSON 1.0 ABOVE HERE ============================================= #

# --- PUBLIC METHODS ABOVE HERE -------------------------------------------------------------------------------- #
