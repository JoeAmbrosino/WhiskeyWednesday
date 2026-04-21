# Phase 1: Backend Cutover - COMPLETE ✅

## Summary

Successfully migrated the iOS app from direct Elasticsearch access to the whiskeyweds.com API endpoints.

## Changes Made

### 1. **ElasticSearchClient.swift** - Core API Migration

#### Removed:
- Direct Elasticsearch URL: `https://whiskey.es.us-east-2.aws.elastic-cloud.com`
- Hardcoded API key
- Index name constants (`scotch_review`, `whiskey_favorites`)
- Authorization headers with API key

#### Added:
- New base URL: `https://whiskeyweds.com`
- Removed API key (Worker handles server-side auth)
- HTTP helper methods now only send `Content-Type: application/json`

#### Endpoint Migrations:

| Old (Direct ES) | New (Web API) | Status |
|----------------|---------------|--------|
| `POST /scotch_review/_search` | `GET /api/whiskey/search?q=...&mode=semantic` | ✅ |
| `GET /scotch_review/_count` | `GET /api/whiskey/count` | ✅ |
| `POST /scotch_review/_search` (all names) | `GET /api/whiskey/names` | ✅ |
| `POST /scotch_review/_search` (by name) | `GET /api/whiskey/details?name=...` | ✅ |
| `PUT /whiskey_users/_doc/{id}` | `POST /api/whiskey/login` | ✅ |
| `POST /whiskey_users/_search` | `GET /api/whiskey/users` | ✅ (fallback) |
| `PUT /whiskey_favorites/_doc/{id}` | `POST /api/whiskey/favorites` | ✅ |
| `DELETE /whiskey_favorites/_doc/{id}` | `DELETE /api/whiskey/favorites/{user}/{scotch}` | ✅ |
| `POST /whiskey_favorites/_search` | `GET /api/whiskey/favorites/{user}` | ✅ |
| `POST /whiskey_reference_standards/_search` | `GET /api/whiskey/standards` | ✅ |
| `GET /whiskey_reference_standards/_doc/{id}` | Client-side filter on all standards | ✅ |
| `POST /scotch_review/_search` (by standard) | `GET /api/whiskey/reviews/by-standard?standard_id=...` | ✅ |
| `POST /whiskey_featured/_search` | `GET /api/whiskey/featured` | ✅ |
| `POST /whiskey_featured/_doc` | `POST /api/whiskey/featured/set` | ✅ (iOS admin only) |

### 2. **SearchViewModel.swift** - Search Migration

#### Changed:
- Removed `QueryBuilder.build()` Elasticsearch query construction
- Now calls `client.search(query:size:from:mode:)` with plain text
- Server-side handles query parsing and semantic search
- Kept client-side price filtering for compatibility

### 3. **Temporary Bartender Implementation**

- `bartenderChat()` now uses the new `search()` method with semantic mode
- Will be replaced with SSE streaming in Phase 2

---

## API Response Formats Expected

Based on CLAUDE.md, the web API should return:

### Search Response
```json
{
  "hits": {
    "total": {"value": 123, "relation": "eq"},
    "hits": [
      {
        "_id": "...",
        "_score": 1.23,
        "_source": {
          "name": "Highland Park 12",
          "description": "...",
          "price": "45.99",
          "currency": "$",
          "category": "Single Malt",
          "review_point": 88,
          "standard_id": "swa_single_malt"
        },
        "highlight": {
          "name": ["<em>Highland Park</em> 12"],
          "description": ["smooth <em>single malt</em>"]
        }
      }
    ]
  }
}
```

### Favorites Response
```json
{
  "favorites": [
    {
      "scotch_id": "abc123",
      "name": "Lagavulin 16",
      "description": "...",
      "price": "89.99",
      "currency": "$",
      "date_added": "2026-04-18T12:00:00Z"
    }
  ]
}
```

### Standards Response
```json
{
  "standards": [
    {
      "id": "swa_single_malt",
      "source": "SWA",
      "category_name": "Single Malt Scotch Whisky",
      "definition": "...",
      "grain_requirements": {...},
      "distillation_requirements": {...},
      "aging_requirements": {...}
    }
  ]
}
```

### Featured Response
```json
{
  "featured": {
    "_id": "xyz789",
    "scotch_name": "Highland Park 18",
    "featured_date": "2026-04-15T00:00:00Z",
    "set_by": "admin",
    "notes": "Exceptional balanced Highland whisky"
  }
}
```

---

## Testing Checklist

### ✅ Phase 1 Testing Required:

- [ ] **Search Tab**
  - [ ] Search for "smoky" returns results
  - [ ] Price filtering works (e.g., "under 50")
  - [ ] Pagination works
  - [ ] Review count displays correctly
  
- [ ] **Browse Tab**
  - [ ] All whiskey names load
  - [ ] Clicking a name shows details
  
- [ ] **Favorites Tab**
  - [ ] Can add favorites (heart button)
  - [ ] Can remove favorites
  - [ ] Favorites persist after relaunch
  
- [ ] **Standards Tab**
  - [ ] All 23 standards load
  - [ ] Can view standard details
  - [ ] "Browse reviews" drill-through works
  
- [ ] **Profile Tab**
  - [ ] Featured Whiskey displays
  - [ ] User stats show correctly
  
- [ ] **Bartender Tab**
  - [ ] Can send messages
  - [ ] Gets whiskey recommendations
  - [ ] Quick prompts work

---

## Known Limitations

1. **Admin features**: `fetchAllUsers()` falls back to empty array if web API doesn't expose this endpoint
2. **Featured history**: Web API only returns current featured, not full history (iOS admin can still set featured)
3. **Search modes**: Currently hardcoded to "semantic" mode - could add UI toggle in future
4. **Error handling**: Network errors will show generic messages - could improve with specific error types

---

## Next Steps

**Phase 2**: Implement SSE streaming for Bartender with:
- Live thinking steps panel
- Inline citations
- Animated cocktail shaker
- Sources panel

This will replace the temporary `bartenderChat()` implementation.

---

## Rollback Plan

If issues arise, revert these two files:
1. `ElasticSearchClient.swift` - Change `baseURL` back to Elastic Cloud URL and restore API key
2. `SearchViewModel.swift` - Restore `QueryBuilder.build()` logic

All other app functionality remains unchanged.
