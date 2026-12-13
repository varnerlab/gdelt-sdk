# Response handlers

Each model has a default handler that converts a response to a DataFrame. To parse a saved response, call its handler with the model **type** and the response body. Query results, inventories, and lookup tables take a `String`. Compressed dataset files take a `Vector{UInt8}`.

```@example
using GdeltSDK

path = joinpath(pkgdir(GdeltSDK), "test", "fixtures", "v2_gkg.zip")
articles = process_gkg_file_response_dataframe(MyGdeltGkgFileEndpointModel, read(path))
size(articles)
```

The pair returned by `size(...)` gives the number of article records and columns in the saved sample. To count rows the GKG handler omitted because they had the wrong number of fields, import `metadata` with `using DataFrames: metadata` and call `metadata(articles, "malformed_rows")`.

## Articles, images, and timelines

```@docs
process_articles_response_dataframe
process_context_articles_response_dataframe
process_images_response_dataframe
process_timeline_response_dataframe
process_timeline_raw_response_dataframe
process_timeline_info_response_dataframe
process_tonechart_response_dataframe
process_wordcloud_response_dataframe
```

## Television and geographic features

```@docs
process_clips_response_dataframe
process_stations_response_dataframe
process_chart_response_dataframe
process_entities_response_dataframe
process_trending_topics_response_dataframe
process_geojson_response_dataframe
```

## Inventories, archives, and lookup tables

```@docs
process_file_list_response_dataframe
process_events_file_response_dataframe
process_mentions_file_response_dataframe
process_gkg_file_response_dataframe
process_v1_events_file_response_dataframe
process_v1_gkg_file_response_dataframe
process_v1_gkg_counts_file_response_dataframe
process_json_lines_file_response_dataframe
process_tabbed_file_response_dataframe
process_visual_gkg_file_response_dataframe
process_lookup_response_dataframe
```
