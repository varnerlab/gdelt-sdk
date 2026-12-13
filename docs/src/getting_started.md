# Getting started

GDELT publishes an inventory of the newest event, mention, and Global Knowledge Graph (GKG) files. Each GKG record describes one article. This example builds the inventory request, reads a saved inventory, and uses the GKG entry to find the address of the article archive.

## Start Julia

From the repository folder, install the project dependencies and start Julia 1.10 or later with the package loaded.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate()'
julia --project=. --startup-file=no -i -e 'using GdeltSDK'
```

## Build the inventory request

A client holds the GDELT host addresses and the request settings. The latest-files model takes no arguments for the English inventory. The `url(...)` function returns the address you would request from GDELT.

```@example inventory
using GdeltSDK

client = GdeltClient()
inventory = build(MyGdeltLatestFilesEndpointModel)
url(client, inventory)
```

## Read the file names

The repository includes an inventory captured on December 12, 2026. The response handler takes the saved text and returns a table with the same columns as a live call to `api(client, inventory)`. The table gives each file's UTC batch time, address, name, size in bytes, and MD5 hash.

```@example inventory
path = joinpath(pkgdir(GdeltSDK), "test", "fixtures", "lastupdate.txt")
files = process_file_list_response_dataframe(typeof(inventory), read(path, String))
files[:, [:time, :name, :size]]
```

## Select the article archive

The GKG file name ends in `.gkg.csv.zip`. Its batch stamp is the 14 digits before the first period. Pass the stamp to the GKG file model to recover the archive address.

```@example inventory
name = only(files.name[endswith.(files.name, ".gkg.csv.zip")])
stamp = first(split(name, '.'))
batch = build(MyGdeltGkgFileEndpointModel, (stamp = stamp,))
url(client, batch)
```

For a live batch, the call `api(client, batch)` downloads the archive and returns the article records as a DataFrame. The call `download(client, batch, directory)` saves the ZIP in the folder named by `directory`. The [files reference](endpoints/files.md) gives the column names and the models for related archives.
