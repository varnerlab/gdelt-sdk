# TV 2.0 and TV AI

TV 2.0 searches the closed captions of 15-second clips from the Internet Archive's Television News Archive. TV AI searches individual seconds of airtime using closed captions, machine transcripts, text recognized on screen, and visual labels. The two station-detail models report which stations each service covers and the dates available for each station.

In the station list checked on December 12, 2026, the latest TV 2.0 broadcast was dated October 10, 2024. This example selects one week within that archive and requests hourly coverage for a topic on CNN.

```@example
using GdeltSDK

query = build(MyGdeltTelevisionTimelineVolumeEndpointModel, (
    query = "inflation station:CNN",
    startdatetime = "20240901000000", enddatetime = "20240908000000", dateres = "hour",
))
url(GdeltClient(), query)
```

## TV 2.0 clips, stations, and programs

```@docs
MyGdeltTelevisionClipGalleryEndpointModel
build(::Type{MyGdeltTelevisionClipGalleryEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionClipGalleryEndpointModel)
MyGdeltTelevisionStationDetailsEndpointModel
build(::Type{MyGdeltTelevisionStationDetailsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionStationDetailsEndpointModel)
MyGdeltTelevisionStationChartEndpointModel
build(::Type{MyGdeltTelevisionStationChartEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionStationChartEndpointModel)
MyGdeltTelevisionShowChartEndpointModel
build(::Type{MyGdeltTelevisionShowChartEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionShowChartEndpointModel)
MyGdeltTelevisionTrendingTopicsEndpointModel
build(::Type{MyGdeltTelevisionTrendingTopicsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionTrendingTopicsEndpointModel)
MyGdeltTelevisionWordCloudEndpointModel
build(::Type{MyGdeltTelevisionWordCloudEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionWordCloudEndpointModel)
```

## TV 2.0 timelines

```@docs
MyGdeltTelevisionTimelineVolumeEndpointModel
build(::Type{MyGdeltTelevisionTimelineVolumeEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionTimelineVolumeEndpointModel)
MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel
build(::Type{MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionTimelineVolumeNormalizedEndpointModel)
MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel
build(::Type{MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionTimelineVolumeHeatmapEndpointModel)
MyGdeltTelevisionTimelineVolumeStreamEndpointModel
build(::Type{MyGdeltTelevisionTimelineVolumeStreamEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionTimelineVolumeStreamEndpointModel)
```

## TV AI clips, stations, and programs

```@docs
MyGdeltTelevisionAIClipGalleryEndpointModel
build(::Type{MyGdeltTelevisionAIClipGalleryEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIClipGalleryEndpointModel)
MyGdeltTelevisionAIStationDetailsEndpointModel
build(::Type{MyGdeltTelevisionAIStationDetailsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIStationDetailsEndpointModel)
MyGdeltTelevisionAIStationChartEndpointModel
build(::Type{MyGdeltTelevisionAIStationChartEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIStationChartEndpointModel)
MyGdeltTelevisionAIShowChartEndpointModel
build(::Type{MyGdeltTelevisionAIShowChartEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIShowChartEndpointModel)
```

## TV AI timelines

```@docs
MyGdeltTelevisionAITimelineVolumeEndpointModel
build(::Type{MyGdeltTelevisionAITimelineVolumeEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAITimelineVolumeEndpointModel)
MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel
build(::Type{MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAITimelineVolumeNormalizedEndpointModel)
MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel
build(::Type{MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAITimelineVolumeHeatmapEndpointModel)
MyGdeltTelevisionAITimelineVolumeStreamEndpointModel
build(::Type{MyGdeltTelevisionAITimelineVolumeStreamEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAITimelineVolumeStreamEndpointModel)
```

## TV AI words and entities

Use `cap:` to search closed captions, `asr:` for machine transcripts, and `ocr:` for on-screen text. The entity-detail models list the identifiers that `capnlp:` accepts for entities in captions and `visual:` accepts for labels in the picture.

```@docs
MyGdeltTelevisionAIWordCloudCapEndpointModel
build(::Type{MyGdeltTelevisionAIWordCloudCapEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIWordCloudCapEndpointModel)
MyGdeltTelevisionAIWordCloudAsrEndpointModel
build(::Type{MyGdeltTelevisionAIWordCloudAsrEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIWordCloudAsrEndpointModel)
MyGdeltTelevisionAIWordCloudOcrEndpointModel
build(::Type{MyGdeltTelevisionAIWordCloudOcrEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIWordCloudOcrEndpointModel)
MyGdeltTelevisionAIWordCloudCapNlpEndpointModel
build(::Type{MyGdeltTelevisionAIWordCloudCapNlpEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIWordCloudCapNlpEndpointModel)
MyGdeltTelevisionAIWordCloudVisualEndpointModel
build(::Type{MyGdeltTelevisionAIWordCloudVisualEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIWordCloudVisualEndpointModel)
MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel
build(::Type{MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAICapNlpEntityDetailsEndpointModel)
MyGdeltTelevisionAIVisualEntityDetailsEndpointModel
build(::Type{MyGdeltTelevisionAIVisualEntityDetailsEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionAIVisualEntityDetailsEndpointModel)
```
