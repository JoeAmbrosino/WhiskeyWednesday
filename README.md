# Whiskey Wednesday

A native iOS app for searching and browsing scotch whiskey reviews, powered by whiskeyweds.com. Current version: **v2.1.0**.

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
- **Favorites** -- Saved to your whiskeyweds.com account, so they match on the web
- **Tasting notes** -- Write your own notes (up to 2,000 characters) on any favorite; they are shared with the website
- **Profile** -- Sign-in, About, and admin screens that need a passcode
- **Bartender** -- Streaming (SSE) chat assistant backed by `whiskeyweds.com`, with a live Thinking panel, citations and sources
- **Dark Theme** -- Matches the Whiskey World web app aesthetic

## Tech Stack

- **SwiftUI** (iOS 17+), Swift 6
- **URLSession** for the whiskeyweds.com API; SSE client for the Bartender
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
├── Models/        -- Review, category, standard, featured-whiskey and API response types
├── Services/      -- WhiskeyAPIClient, AdminPasscode, Bartender streaming views
├── ViewModels/    -- Search, Browse, Favorites, Featured; SSE client and models
├── Views/         -- SwiftUI views organized by tab (Search, Browse, Standards, Favorites, Shared)
├── Theme/         -- Color palette and styling constants
└── Extensions/    -- String highlight helpers
```

Data (search, browse, featured, favorites, standards, users) comes from the `whiskeyweds.com` API, which also interprets the search text. The app contains no database address or key. The website checks the admin passcode, which the app keeps in the Keychain.

See `OVERVIEW.md` for the original v1 design notes and `docs/notes/` for feature and debugging history.

## Related

Companion to the [Whiskey World](https://github.com/JoeAmbrosino/devproj) web app (FastAPI) and the whiskeyweds.com site.
