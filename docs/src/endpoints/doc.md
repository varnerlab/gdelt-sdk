# DOC 2.0

DOC 2.0 searches the full text of online news. Use the article list for titles and source URLs, a timeline for changes in coverage, and the tone chart for the distribution of article tone. The volume timeline reports the percentage of monitored articles that match in each interval. The raw volume timeline gives both the matching count and the total number monitored.

A request can use a relative duration such as `"1d"` or explicit UTC dates. GDELT documents searches back to January 2017. For a window longer than three months, modes other than timelines search the final three months of the window.

```@example
using GdeltSDK

query = build(MyGdeltDocTimelineVolumeRawEndpointModel, (
    query = "inflation", startdatetime = "20240901000000", enddatetime = "20241001000000",
))
url(GdeltClient(), query)
```

## Articles and tone

```@docs
MyGdeltDocArticleListEndpointModel
build(::Type{MyGdeltDocArticleListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocArticleListEndpointModel)
MyGdeltDocToneChartEndpointModel
build(::Type{MyGdeltDocToneChartEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocToneChartEndpointModel)
```

## Timelines

```@docs
MyGdeltDocTimelineVolumeEndpointModel
build(::Type{MyGdeltDocTimelineVolumeEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineVolumeEndpointModel)
MyGdeltDocTimelineVolumeRawEndpointModel
build(::Type{MyGdeltDocTimelineVolumeRawEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineVolumeRawEndpointModel)
MyGdeltDocTimelineVolumeInfoEndpointModel
build(::Type{MyGdeltDocTimelineVolumeInfoEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineVolumeInfoEndpointModel)
MyGdeltDocTimelineToneEndpointModel
build(::Type{MyGdeltDocTimelineToneEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineToneEndpointModel)
MyGdeltDocTimelineLanguageEndpointModel
build(::Type{MyGdeltDocTimelineLanguageEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineLanguageEndpointModel)
MyGdeltDocTimelineSourceCountryEndpointModel
build(::Type{MyGdeltDocTimelineSourceCountryEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocTimelineSourceCountryEndpointModel)
```

## Images

The `ImageCollage`, `ImageCollageInfo`, `WordCloudImageTags`, and `WordCloudImageWebTags` modes use the Visual Global Knowledge Graph. In the December 12, 2026 checks, the newest Visual GKG file was dated February 22, 2022, and searches of recent coverage in those four modes returned no rows. The `ImageCollageShare` mode uses the image that an article specifies for social sharing.

```@docs
MyGdeltDocImageCollageEndpointModel
build(::Type{MyGdeltDocImageCollageEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocImageCollageEndpointModel)
MyGdeltDocImageCollageInfoEndpointModel
build(::Type{MyGdeltDocImageCollageInfoEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocImageCollageInfoEndpointModel)
MyGdeltDocImageCollageShareEndpointModel
build(::Type{MyGdeltDocImageCollageShareEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocImageCollageShareEndpointModel)
MyGdeltDocWordCloudImageTagsEndpointModel
build(::Type{MyGdeltDocWordCloudImageTagsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocWordCloudImageTagsEndpointModel)
MyGdeltDocWordCloudImageWebTagsEndpointModel
build(::Type{MyGdeltDocWordCloudImageWebTagsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDocWordCloudImageWebTagsEndpointModel)
```
