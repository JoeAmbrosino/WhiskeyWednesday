# Whiskey Wednesday

A native iOS app for searching and browsing scotch whiskey reviews, powered by Elasticsearch.

## Features

- **Natural Language Search** -- Search scotch reviews with plain English queries
  - Price filtering: "under 50", "over 100", "between 30 and 60"
  - Currency filtering: "GBP", "dollars", "euros"
  - Exact match: `"Highland Park"` (with quotes)
  - Fuzzy text search: "smoky", "fruity sweet"
  - Tappable hint chips for quick example searches
- **Browse** -- Alphabetical list of all scotch names with search filtering
- **Scotch Detail** -- Full reviews with descriptions and prices for each scotch
- **Favorites** -- Save scotches locally with SwiftData persistence
- **Dark Theme** -- Matches the Whiskey World web app aesthetic

## Tech Stack

- **SwiftUI** (iOS 17+)
- **SwiftData** for local favorites persistence
- **URLSession** for direct Elasticsearch API calls
- **Xcode 16+**
- **xcodegen** for project generation

## Getting Started

1. Clone the repo
2. Run `xcodegen generate` (if project.yml changed)
3. Open `WhiskeyWednesday.xcodeproj` in Xcode
4. Build and run on simulator or device (iOS 17+)

## Architecture

```
WhiskeyWednesday/
├── App/           -- Entry point, ContentView with TabView
├── Models/        -- ScotchReview, ES response types, SwiftData models
├── Services/      -- ElasticSearchClient, QueryParser, QueryBuilder
├── ViewModels/    -- Search, Browse, Favorites view models
├── Views/         -- SwiftUI views organized by tab
├── Theme/         -- Color palette and styling constants
└── Extensions/    -- String highlight helpers
```

The app connects directly to an Elastic Cloud cluster containing scotch review data. Natural language queries are parsed client-side using regex patterns (ported from the Python web app) and converted to Elasticsearch bool queries.

## Related

This app is a companion to the [Whiskey World](https://github.com/JoeAmbrosino/devproj) web page built with FastAPI.
