# Context 2.0

Context 2.0 searches sentences from the last 72 hours of monitored news. Each row contains one matching sentence and its surrounding text. GDELT returns at most one sentence per article. The `isquote` option restricts matches to sentences containing a quotation mark.

```@example
using GdeltSDK

query = build(MyGdeltContextArticleListEndpointModel, (
    query = "inflation", timespan = "24H", isquote = true, maxrecords = 10,
))
url(GdeltClient(), query)
```

```@docs
MyGdeltContextArticleListEndpointModel
build(::Type{MyGdeltContextArticleListEndpointModel}, ::NamedTuple)
url(::GdeltClient, ::MyGdeltContextArticleListEndpointModel)
```
