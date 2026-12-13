# GdeltSDK.jl

GdeltSDK.jl reads news coverage from the Global Database of Events, Language, and Tone (GDELT). You can search for articles, find where a topic appeared on television, or download the records that GDELT publishes in batches. Each endpoint has a Julia model that describes one request.

To build a request and read a saved response in Julia, follow the [getting started guide](getting_started.md). The [recorder guide](recorder.md) explains how to save article records that match your keywords or themes as GDELT publishes each batch.

## Choose an endpoint

| What do you want to find? | Endpoint |
|:---|:---|
| Articles on a topic, their tone, or the share of news coverage over time | [DOC 2.0](endpoints/doc.md) |
| A sentence containing the search terms, with the surrounding text | [Context 2.0](endpoints/context.md) |
| Television captions, machine transcripts, or text and objects on screen | [TV 2.0 and TV AI](endpoints/television.md) |
| Coordinates of places mentioned in the news | [GKG GeoJSON 1.0](endpoints/geo.md) |
| The newest batch or the names and dates of archived files | [File lists](endpoints/filelists.md) |
| Records from a specific batch, archive, or broadcast | [Files](endpoints/files.md) |
| Language codes, country codes, themes, image tags, or measures of article content | [Lookup tables](endpoints/lookup.md) |
