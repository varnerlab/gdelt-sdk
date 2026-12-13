# Files

File models select one published archive. For a GDELT 2.0 quarter-hour batch, use its 14-digit UTC stamp and choose the events, mentions, or Global Knowledge Graph (GKG) model. Events describe coded interactions, mentions identify articles reporting on those events, and GKG records give article-level details such as themes and people.

The call `api(client, model)` parses the archive into a table. For the GDELT 1.0 multi-year events archive and the monthly Geographic Graph archives, use `download(client, model, directory)` to stream the compressed file to disk. The SDK refuses to load either archive into memory. The [file lists](filelists.md) give the dates and file names GDELT publishes.

## Event, mention, and GKG records

```@docs
MyGdeltEventsFileEndpointModel
build(::Type{MyGdeltEventsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltEventsFileEndpointModel)
MyGdeltMentionsFileEndpointModel
build(::Type{MyGdeltMentionsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltMentionsFileEndpointModel)
MyGdeltGkgFileEndpointModel
build(::Type{MyGdeltGkgFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltGkgFileEndpointModel)
MyGdeltV1EventsFileEndpointModel
build(::Type{MyGdeltV1EventsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltV1EventsFileEndpointModel)
MyGdeltV1GkgFileEndpointModel
build(::Type{MyGdeltV1GkgFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltV1GkgFileEndpointModel)
MyGdeltV1GkgCountsFileEndpointModel
build(::Type{MyGdeltV1GkgCountsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltV1GkgCountsFileEndpointModel)
```

## Article lists and graphs

```@docs
MyGdeltArticleListFileEndpointModel
build(::Type{MyGdeltArticleListFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltArticleListFileEndpointModel)
MyGdeltQuotationGraphFileEndpointModel
build(::Type{MyGdeltQuotationGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltQuotationGraphFileEndpointModel)
MyGdeltEmbeddedMetadataGraphFileEndpointModel
build(::Type{MyGdeltEmbeddedMetadataGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltEmbeddedMetadataGraphFileEndpointModel)
MyGdeltRelationshipGraphFileEndpointModel
build(::Type{MyGdeltRelationshipGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltRelationshipGraphFileEndpointModel)
MyGdeltDifferenceGraphFileEndpointModel
build(::Type{MyGdeltDifferenceGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltDifferenceGraphFileEndpointModel)
MyGdeltFrontpageGraphFileEndpointModel
build(::Type{MyGdeltFrontpageGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltFrontpageGraphFileEndpointModel)
MyGdeltGeographicGraphFileEndpointModel
build(::Type{MyGdeltGeographicGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltGeographicGraphFileEndpointModel)
MyGdeltEntityGraphFileEndpointModel
build(::Type{MyGdeltEntityGraphFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltEntityGraphFileEndpointModel)
MyGdeltVisualGkgFileEndpointModel
build(::Type{MyGdeltVisualGkgFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltVisualGkgFileEndpointModel)
```

## Word and character sequences

An n-gram is a sequence of words or characters. The Web News, television, and radio datasets use different units of observation. For example, Web News NGrams 3.0 records individual occurrences with surrounding text, while Television News NGrams 2.0 gives phrase counts for ten-minute intervals of a show.

```@docs
MyGdeltWebNGramsFileEndpointModel
build(::Type{MyGdeltWebNGramsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltWebNGramsFileEndpointModel)
MyGdeltWebCharGramsFileEndpointModel
build(::Type{MyGdeltWebCharGramsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltWebCharGramsFileEndpointModel)
MyGdeltWebNGrams3FileEndpointModel
build(::Type{MyGdeltWebNGrams3FileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltWebNGrams3FileEndpointModel)
MyGdeltTelevisionNGramsFileEndpointModel
build(::Type{MyGdeltTelevisionNGramsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionNGramsFileEndpointModel)
MyGdeltTelevisionNGrams2FileEndpointModel
build(::Type{MyGdeltTelevisionNGrams2FileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionNGrams2FileEndpointModel)
MyGdeltRadioNGramsFileEndpointModel
build(::Type{MyGdeltRadioNGramsFileEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltRadioNGramsFileEndpointModel)
```
