# Search Issue Debug — RESOLVED

## Status: ✅ Fixed (April 2026)

> **Replaced in December 2026:** the website now provides everything the app needs, and the app
> uses it through `WhiskeyAPIClient.swift`. Do not go back to the direct connection described here.

## Root Cause

The last commit rewrote `ElasticSearchClient.swift` to use a web API at
`https://whiskeyweds.com/api/whiskey/...` without authentication. Those
endpoints were either missing, returning errors, or had incompatible response
formats, causing **all data retrieval to fail** (search, browse, featured
whiskey, favorites, standards, admin users).

Older builds on other phones kept working because they used the original
direct Elasticsearch connection.

## The Fix

Reverted `ElasticSearchClient.swift` to connect directly to Elasticsearch:

| Setting | Old (broken) | Fixed |
|---------|-------------|-------|
| `baseURL` | `https://whiskeyweds.com` | `https://whiskey.es.us-east-2.aws.elastic-cloud.com` |
| Auth | None | `ApiKey` header |
| Search | GET `/api/whiskey/search?q=...` | POST `/scotch_review/_search` (via QueryBuilder) |
| Browse | GET `/api/whiskey/names` | POST `/scotch_review/_search` (10k names) |
| Featured | GET `/api/whiskey/featured` | POST `/whiskey_featured/_search` |
| Favorites | GET `/api/whiskey/favorites/{uuid}` | POST `/whiskey_favorites/_search` |
| Standards | GET `/api/whiskey/standards` | POST `/whiskey_reference_standards/_search` |
| Users | GET `/api/whiskey/users` | POST `/whiskey_users/_search` |

## Key files changed

- `WhiskeyWednesday/Services/ElasticSearchClient.swift` — full revert to direct ES

## Note on Bartender (SSE)

The Bartender chat feature intentionally still uses `https://whiskeyweds.com/api/whiskey/bartender/chat`
for SSE streaming — that endpoint works and is separate from the data retrieval endpoints.
