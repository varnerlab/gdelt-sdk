# GDELT sources that the package does not cover

Checked on 2026-12-12. The inclusion rule of the design: a dataset is in the package when a file of the dataset answers HTTP `200`.

## The five datasets that the design left open

| Dataset | Address tried | Status | Result |
|---|---|---|---|
| Web News NGrams 3.0 | `https://data.gdeltproject.org/gdeltv3/webngrams/20261212120100.webngrams.json.gz` | `200` | In: `MyGdeltWebNGrams3FileEndpointModel` |
| GDELT Article List | `https://data.gdeltproject.org/gdeltv3/gal/20261212120100.gal.json.gz` | `200` | In: `MyGdeltArticleListFileEndpointModel` |
| Radio News NGrams | `https://data.gdeltproject.org/gdeltv3/iaradio/ngrams/20200601.txt` | `200` | In: `MyGdeltRadioNGramsFileListEndpointModel` and `MyGdeltRadioNGramsFileEndpointModel`. The newest list is of 2023-08-16. |
| Visual Global Entity Graph 2.0 | `https://data.gdeltproject.org/gdeltv3/iatv/vgegv2/20200601.txt` and `.../20240601.txt` | `404` | Out |
| Television advertising inventory files | `https://data.gdeltproject.org/gdeltv3/iatv/aif/20200601.captime.txt` and `.../20200601.ttxt.txt` | `404` | Out |

The announcement of the advertising inventory files also names the Television News NGrams 2.0 dataset. Its list `https://data.gdeltproject.org/gdeltv3/iatv/ngramsv2/20200601.txt` answered `200`, so the dataset is in: `MyGdeltTelevisionNGrams2FileListEndpointModel` and `MyGdeltTelevisionNGrams2FileEndpointModel`. The newest list is of 2024-10-10.

## Other sources that are out

- The DOC 2.0 modes `ArtGallery` and `ImageGallery` return HTML only. With `format=json` GDELT answers "Article Gallery and Image Gallery modes only support HTML output format."
- Two datasets that GDELT's blog names, and GDELT's data page does not, were not tried: the television ngrams of machine transcripts and on-screen text (`announcing-the-new-television-news-ngram-dataset-asr-translated-asr-ocr-trigrams`), and the 2018-2019 Global Frontpage Graph linguistic ngrams.
- The lists `LASTUPDATE.TXT` and `MASTERFILELIST.TXT` do not exist for the Quotation, Embedded Metadata, Relationship, and Difference graphs, for Web News NGrams 3.0, or for the Article List, and the Visual GKG has no master file list. Those datasets have file models only.
