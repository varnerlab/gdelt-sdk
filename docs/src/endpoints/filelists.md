# File lists

An inventory gives the UTC time, URL, and name of each file. The `size` column gives bytes and the `md5` column holds the MD5 hash when GDELT publishes those values. The [getting started guide](../getting_started.md) shows how to use an inventory entry to build a file request.

The GDELT 2.0 master file list, Entity Graph file list, and Web NGrams file list accept inclusive `start` and `stop` bounds as UTC `DateTime` values. The client downloads the full inventory to a temporary file and keeps matching rows as it reads the file.

## GDELT 2.0 and 1.0

Use the GDELT 2.0 latest-files model for the newest batch or the master file list for an archive window. Both default to the English inventory and accept `translated = true` for the translated inventory. For the GDELT 1.0 events and GKG lists, `api(...)` joins the published sizes and MD5 hashes by file name.

```@docs
MyGdeltLatestFilesEndpointModel
build(::Type{MyGdeltLatestFilesEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltLatestFilesEndpointModel)
MyGdeltMasterFileListEndpointModel
build(::Type{MyGdeltMasterFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltMasterFileListEndpointModel)
MyGdeltV1EventsFileListEndpointModel
build(::Type{MyGdeltV1EventsFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltV1EventsFileListEndpointModel)
MyGdeltV1GkgFileListEndpointModel
build(::Type{MyGdeltV1GkgFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltV1GkgFileListEndpointModel)
```

## Graph inventories

```@docs
MyGdeltFrontpageGraphLatestFilesEndpointModel
build(::Type{MyGdeltFrontpageGraphLatestFilesEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltFrontpageGraphLatestFilesEndpointModel)
MyGdeltGeographicGraphFileListEndpointModel
build(::Type{MyGdeltGeographicGraphFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltGeographicGraphFileListEndpointModel)
MyGdeltEntityGraphFileListEndpointModel
build(::Type{MyGdeltEntityGraphFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltEntityGraphFileListEndpointModel)
MyGdeltVisualGkgLatestFilesEndpointModel
build(::Type{MyGdeltVisualGkgLatestFilesEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltVisualGkgLatestFilesEndpointModel)
```

## Word and character inventories

```@docs
MyGdeltWebNGramsLatestFilesEndpointModel
build(::Type{MyGdeltWebNGramsLatestFilesEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltWebNGramsLatestFilesEndpointModel)
MyGdeltWebNGramsFileListEndpointModel
build(::Type{MyGdeltWebNGramsFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltWebNGramsFileListEndpointModel)
MyGdeltTelevisionNGramsFileListEndpointModel
build(::Type{MyGdeltTelevisionNGramsFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionNGramsFileListEndpointModel)
MyGdeltTelevisionNGrams2FileListEndpointModel
build(::Type{MyGdeltTelevisionNGrams2FileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltTelevisionNGrams2FileListEndpointModel)
MyGdeltRadioNGramsFileListEndpointModel
build(::Type{MyGdeltRadioNGramsFileListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltRadioNGramsFileListEndpointModel)
```
