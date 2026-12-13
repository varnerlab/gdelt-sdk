# GKG GeoJSON 1.0

The Global Knowledge Graph (GKG) GeoJSON endpoint finds places mentioned in articles whose themes, people, or organizations match the search. The search covers up to the most recent 24 hours. By default each row pairs an article with a place. Set `outputtype = 2` to group mentions by place and 15-minute interval.

The model accepts a duration in minutes. This example builds the URL for the past six hours of coverage tagged with the `FOOD_SECURITY` theme. The [GeoJSON response handler](@ref process_geojson_response_dataframe) gives the coordinate columns and the fields taken from each feature.

```@example
using GdeltSDK

query = build(MyGdeltGkgGeoJsonEndpointModel, (
    query = "FOOD_SECURITY", timespan = 360, outputtype = 2,
))
url(GdeltClient(), query)
```

```@docs
MyGdeltGkgGeoJsonEndpointModel
build(::Type{MyGdeltGkgGeoJsonEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltGkgGeoJsonEndpointModel)
```
