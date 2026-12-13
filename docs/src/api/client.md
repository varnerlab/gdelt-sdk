# Client and request errors

A `GdeltClient` holds the hosts for query APIs and downloadable data. GDELT requires no credentials. To allow more time between searches, pass a larger interval to the keyword constructor.

```julia
using GdeltSDK

client = GdeltClient(min_interval_seconds = 10.0)
```

Clients in one Julia process share a clock for the query host. With default settings the client waits at least five seconds between requests to that host. Separate Julia processes keep separate clocks.

On December 12, 2026, the query host returned HTTP 429 (too many requests) for 43 of 67 requests spaced about five minutes apart. The other 24 requests succeeded. In a separate check that day, all 40 endpoint models that read from the file host returned rows.

After HTTP 429, a server error of 500 or above, or a transport failure, the default client waits 15, 30, and 60 seconds before successive retries. A `GdeltError` carries the URL, a message, and the HTTP status. The status is `nothing` if no response arrived. A status of `200` can accompany an error message from GDELT in the response body.

```@docs
GdeltClient
GDELT_API_BASE_URL
GDELT_DATA_BASE_URL
GdeltError
```
