# Lookup tables

Lookup models require no parameters. Country and language tables pair codes with names. The themes and image-tag tables give the labels used to search news coverage. The Global Content Analysis Measures (GCAM) codebook identifies the dimensions in the `GCAM` field of a Global Knowledge Graph article record.

The example reads a saved excerpt of the country table and finds the two-letter code for Afghanistan. Use a country code with the `sourcecountry:` operator in a DOC 2.0 query.

```@example
using GdeltSDK

model = build(MyGdeltCountriesLookupEndpointModel)
path = joinpath(pkgdir(GdeltSDK), "test", "fixtures", "lookup_countries.txt")
countries = process_lookup_response_dataframe(typeof(model), read(path, String))
only(countries.code[countries.name .== "Afghanistan"])
```

## Countries, languages, and themes

```@docs
MyGdeltCountriesLookupEndpointModel
build(::Type{MyGdeltCountriesLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltCountriesLookupEndpointModel)
MyGdeltLanguagesLookupEndpointModel
build(::Type{MyGdeltLanguagesLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltLanguagesLookupEndpointModel)
MyGdeltThemesLookupEndpointModel
build(::Type{MyGdeltThemesLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltThemesLookupEndpointModel)
```

## Image tags and content measures

```@docs
MyGdeltImageTagsLookupEndpointModel
build(::Type{MyGdeltImageTagsLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltImageTagsLookupEndpointModel)
MyGdeltImageWebTagsLookupEndpointModel
build(::Type{MyGdeltImageWebTagsLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltImageWebTagsLookupEndpointModel)
MyGdeltGcamCodebookLookupEndpointModel
build(::Type{MyGdeltGcamCodebookLookupEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltGcamCodebookLookupEndpointModel)
```
