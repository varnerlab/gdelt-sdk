# Types and column names

## Package

```@docs
GdeltSDK
```

## Endpoint types

Every concrete model belongs to a family in the endpoint hierarchy. A method taking `AbstractGdeltFileEndpointModel`, for example, accepts any of the archive models on the [files page](../endpoints/files.md).

```@docs
AbstractGdeltEndpointModel
AbstractGdeltQueryEndpointModel
AbstractGdeltDocEndpointModel
AbstractGdeltContextEndpointModel
AbstractGdeltTelevisionEndpointModel
AbstractGdeltGeoEndpointModel
AbstractGdeltFileListEndpointModel
AbstractGdeltFileEndpointModel
AbstractGdeltEventsFileEndpointModel
AbstractGdeltGraphFileEndpointModel
AbstractGdeltLookupEndpointModel
```

## Column names

These constants give the column names, in file order, for the GDELT feeds with fixed layouts. For files that contain one JSON object per line, the keys in the file determine the table columns.

```@docs
GDELT_EVENT_COLUMNS
GDELT_MENTION_COLUMNS
GDELT_GKG_COLUMNS
GDELT_V1_EVENT_COLUMNS
GDELT_V1_GKG_COLUMNS
GDELT_V1_GKG_COUNT_COLUMNS
GDELT_FRONTPAGE_GRAPH_COLUMNS
GDELT_VISUAL_GKG_COLUMNS
GDELT_WEB_NGRAM_COLUMNS
GDELT_WEB_CHARGRAM_COLUMNS
GDELT_TV_NGRAM_COLUMNS
GDELT_TV_NGRAM2_COLUMNS
GDELT_RADIO_NGRAM_COLUMNS
GDELT_GCAM_COLUMNS
```
