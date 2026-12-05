# Whiskey Wednesday

A native iOS app for searching and browsing scotch whiskey reviews, powered by Elasticsearch. Current version: **v2.0**.

## Features

- **Natural Language Search** -- Search reviews with plain English queries
  - Price filtering: "under 50", "over 100", "between 30 and 60"
  - Currency filtering: "GBP", "dollars", "euros"
  - Exact match: `"Highland Park"` (with quotes)
  - Fuzzy text search: "smoky", "fruity sweet"
  - Category chips and tappable hint chips for quick searches
  - "Interpreted as" tags show how a query was parsed
- **Bottle Scanner** -- Camera-based scanner to look up a bottle
- **Featured Whiskey** -- Highlighted pick on the Search tab (editable by admins)
- **Browse** -- Alphabetical list of all scotches with filtering; detail view shows every review and price
- **Standards** -- Reference-standard whiskeys by category, with their reviews
- **Favorites** -- Saved per user in Elasticsearch
- **Profile** -- Sign-in, About, and an admin users panel
- **Bartender** -- Streaming (SSE) chat assistant backed by `whiskeyweds.com`
- **Dark Theme** -- Matches the Whiskey World web app aesthetic

## Tech Stack

- **SwiftUI** (iOS 17+), Swift 6
- **URLSession** for direct Elasticsearch API calls; SSE client for the Bartender
- **Xcode 16+**
- **xcodegen** (`project.yml`) for project generation

## Getting Started

1. Clone the repo
2. Open `WhiskeyWednesday.xcodeproj` in Xcode
3. Build and run on a simulator or device (iOS 17+)
4. Run tests with `Cmd+U`

## Architecture

```
WhiskeyWednesday/
├── App/           -- Entry point, ContentView (tabs, Bartender, About), auth, Profile
├── Models/        -- Review, category, standard, featured-whiskey and ES response types
├── Services/      -- ElasticSearchClient, QueryParser, QueryBuilder, Bartender streaming views
├── ViewModels/    -- Search, Browse, Favorites, Featured; SSE client and models
├── Views/         -- SwiftUI views organized by tab (Search, Browse, Standards, Favorites, Shared)
├── Theme/         -- Color palette and styling constants
└── Extensions/    -- String highlight helpers
```

Data (search, browse, featured, favorites, standards, users) is read directly from an Elastic Cloud cluster using an API key; natural language queries are parsed client-side and converted to Elasticsearch bool queries. Only the Bartender chat goes through the `whiskeyweds.com` backend.

See `OVERVIEW.md` for the original v1 design notes and `docs/notes/` for feature and debugging history.

## Related

Companion to the [Whiskey World](https://github.com/JoeAmbrosino/devproj) web app (FastAPI) and the whiskeyweds.com site.
