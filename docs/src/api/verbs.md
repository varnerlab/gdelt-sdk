# Building and reading requests

The call `build(Model, fields)` validates the named fields for a particular endpoint. For a model with no required fields, `build(Model)` uses the defaults. Each endpoint page lists the accepted fields and the corresponding `url(client, model)` method. Calling `url(...)` checks the model again and returns the address without sending a request.

```@docs
build(::Type{T}) where T <: AbstractGdeltEndpointModel
```

## Read a table or save a file

Use `api(client, model)` to get a DataFrame. To process a response yourself, pass a function as the `handler` keyword. The [response handlers](handlers.md) describe the arguments for text and compressed files.

For a file or file list, `download(client, model, directory)` streams the original bytes to disk and returns the local path. For example, downloading the latest-files model saves the inventory text. Downloading the GKG file model saves the ZIP archive.

```@docs
api
download(::GdeltClient, ::Union{AbstractGdeltFileEndpointModel,AbstractGdeltFileListEndpointModel}, ::AbstractString)
```
