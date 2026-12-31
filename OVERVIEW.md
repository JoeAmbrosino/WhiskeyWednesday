# Whiskey Wednesday -- Project Overview

> **Out of date:** these are the original v1 design notes. Since December 2026 the app gets
> all its data from whiskeyweds.com and no longer connects to Elasticsearch, so `ElasticSearchClient`,
> `QueryParser` and `QueryBuilder` are gone. See `README.md` for the current design.

## What Is It?

Whiskey Wednesday is a native iPhone app that lets you search and browse scotch whiskey reviews stored in an Elasticsearch cluster. It's the mobile companion to the Whiskey World web page built with FastAPI, bringing the same search capabilities to your pocket.

## Origin

This app grew out of the **devproj** project -- a FastAPI web application hosted at `http://127.0.0.1:8000/elastic`. The web version featured a scotch review search engine with natural language query parsing, and we wanted to bring that same experience to iOS natively. The natural language parser, Elasticsearch query construction, and even the dark color palette were all ported directly from the Python codebase.

## How It Works

### Data Source

The app connects directly to an **Elastic Cloud** cluster containing scotch review documents in a `scotch_review` index. Each document has:

- **name** -- The scotch name (e.g., "Lagavulin 16", "Highland Park 12")
- **description** -- Tasting notes and review text
- **price** -- Stored as a keyword (string), not numeric
- **currency** -- Symbol like "£", "$", "€"

Authentication uses an API key sent in the `Authorization` header. No backend server is required -- the app talks to Elasticsearch directly.

### Natural Language Search

The core feature is a search bar that understands plain English queries. Under the hood, a `QueryParser` (ported from Python regex patterns) breaks down what you type:

| What You Type | What Happens |
|---------------|-------------|
| `smoky` | Fuzzy text search across name and description |
| `under 50` | Fetches results, then filters to prices below 50 |
| `GBP over 100` | Filters to British pound results above 100 |
| `between 30 and 60` | Price range filter |
| `"Highland Park"` | Exact name match (match_phrase query) |
| `fruity sweet euros` | Text search + currency filter combined |

**Why client-side price filtering?** The `price` field is stored as a keyword in Elasticsearch, not a number. You can't use range queries on keywords. So the app fetches a larger result set and filters prices in Swift -- exactly how the Python web app does it.

The parsed query is then converted by `QueryBuilder` into an Elasticsearch bool query with `must` clauses (exact matches, currency) and `should` clauses (fuzzy text search), sent via `URLSession`.

### The Three Tabs

**Search** -- The main screen. Type a query or tap a hint chip, see results as cards with scotch name, price, description, and relevance score. Results show highlighted matches from Elasticsearch. Tap a card to see full details. Tap the heart to favorite it. Pagination at the bottom for large result sets.

**Browse** -- An alphabetical list of every scotch name in the index (fetched via a 10,000-doc query with deduplication). Has a search/filter bar at the top. Pull to refresh. Tap any name to see all its reviews and price variants.

**Favorites** -- Scotches you've hearted, persisted locally with SwiftData. Shows name, price, description snippet, and date saved. Swipe to delete. Survives app restarts.

## Architecture

```
WhiskeyWednesday/
├── App/
│   ├── WhiskeyWednesdayApp.swift        @main, SwiftData model container
│   └── ContentView.swift                TabView: Search | Browse | Favorites
├── Models/
│   ├── ScotchReview.swift               Core model (id, name, desc, price, currency, highlights)
│   ├── ElasticSearchResponse.swift      Codable types for ES _search and _count responses
│   ├── ParsedQuery.swift                Output of query parsing (clauses, price filters, terms)
│   └── FavoriteScotch.swift             SwiftData @Model for local persistence
├── Services/
│   ├── ElasticSearchClient.swift        URLSession client: search, count, allNames, details
│   ├── QueryParser.swift                Regex-based NL parser (5 patterns + text fallback)
│   └── QueryBuilder.swift               Converts ParsedQuery → ES bool query dictionary
├── ViewModels/
│   ├── SearchViewModel.swift            Search state, pagination, price post-filtering
│   ├── BrowseViewModel.swift            Name list loading, detail fetching
│   └── FavoritesViewModel.swift         Toggle/check favorites via ModelContext
├── Views/
│   ├── Search/
│   │   ├── SearchView.swift             Search bar, hint chips, parsed terms, results, pagination
│   │   ├── SearchResultCard.swift       Card with name, price, description, heart button
│   │   └── SearchResultsList.swift      LazyVStack of result cards
│   ├── Browse/
│   │   ├── BrowseView.swift             Searchable list of all scotch names
│   │   └── ScotchDetailView.swift       Full detail view with all reviews for a name
│   ├── Favorites/
│   │   └── FavoritesView.swift          Saved favorites with swipe-to-delete
│   └── Shared/
│       ├── HintChipsView.swift          Tappable example query chips
│       ├── ParsedTermsView.swift        "Interpreted as:" tags showing parsed intent
│       ├── PaginationControls.swift     Previous/Next page buttons
│       └── LoadingView.swift            Spinner with message
├── Theme/
│   └── AppTheme.swift                   Dark color palette (matches web: #1a1a2e, #fca130, etc.)
└── Extensions/
    └── String+Highlight.swift           Strips <mark> tags, builds AttributedString highlights
```

## Tech Stack

| Technology | Role |
|-----------|------|
| **SwiftUI** | Declarative UI framework (iOS 17+) |
| **SwiftData** | Local persistence for favorites |
| **URLSession** | HTTP networking to Elasticsearch |
| **NSRegularExpression** | Natural language query parsing |
| **JSONSerialization** | Building ES query dictionaries |
| **JSONDecoder** | Decoding ES responses into Codable types |
| **xcodegen** | Generates .xcodeproj from project.yml spec |

## Design Decisions

**Direct ES connection (no backend)** -- The app hits Elasticsearch directly rather than going through the FastAPI server. This means no server dependency, but the API key is embedded in the app. Acceptable for v1 since the key is already public in the web project's source.

**SwiftData over UserDefaults** -- Favorites use SwiftData (`@Model` + `@Query`) for structured persistence with automatic UI updates. Scales better than UserDefaults for future features like tasting notes.

**Dictionary-based query building** -- ES queries are built as `[String: Any]` dictionaries rather than typed Codable structs. This mirrors the Python dict approach and avoids a complex type hierarchy for polymorphic ES clause types. Correctness is ensured by unit tests.

**Client-side price filtering** -- Matches the Python implementation exactly. The price keyword field can't use ES range queries, so we over-fetch and filter in Swift.

## Testing

- **QueryParserTests** -- 12 unit tests covering every parsing pattern (exact match, price under/over/range, currency codes, text search, combined queries)
- **QueryBuilderTests** -- 6 unit tests for ES query construction (match_all fallback, must-only, should-only, combined, request body with/without price filters)
- Run with `Cmd+U` in Xcode

## Color Palette

Ported from the Whiskey World web CSS:

| Token | Hex | Usage |
|-------|-----|-------|
| Background | `#1a1a2e` | Main screen background |
| Card | `#16213e` | Card and section backgrounds |
| Input | `#0f0f1a` | Text field backgrounds |
| Border | `#3a3a5e` | Dividers and card borders |
| Text Primary | `#e8e8e8` | Main text |
| Text Secondary | `#b8b8b8` | Subtitles, captions |
| Accent | `#fca130` | Whiskey orange -- buttons, names, highlights |
| Price | `#49cc90` | Green price display |
| Error | `#f93e3e` | Red -- errors, favorite hearts |
| Link | `#61affe` | Blue -- parsed term tags |

## What's Next

Potential future additions:
- Personal tasting notes on favorited scotches
- Share a scotch review via iOS share sheet
- Offline mode with cached recent searches
- Push notifications for new reviews
- Backend proxy to secure the API key
