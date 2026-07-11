# 🚀 Cosmos AI Explorer

A production-quality SwiftUI app for exploring NASA's universe — built to showcase **Swift 6 strict concurrency**, **Clean Architecture with a plugin-based provider layer**, **Objective-C interoperability**, **Core Data + Core ML personalization**, and **seven NASA APIs** in one cohesive product.

## Screenshots

| Explore | Gallery | Videos |
|:---:|:---:|:---:|
| <img src="docs/screenshots/explore.png" width="260" alt="Explore tab with universal search, today's Astronomy Picture of the Day, and Asteroid Watch" /> | <img src="docs/screenshots/gallery.png" width="260" alt="Gallery tab browsing James Webb Space Telescope imagery in an infinite-scroll grid" /> | <img src="docs/screenshots/videos.png" width="260" alt="Videos tab with launch footage topics, streamed natively with AVPlayer" /> |
| Universal search, today's APOD, Asteroid Watch (NeoWs), space weather (DONKI) | Six categories, infinite scroll, two-tier image cache with prefetching | Topic browsing with native AVPlayer streaming of NASA MP4 renditions |

## Features

- **🔍 Explore** — universal search with local intent classification: "Mars" opens the Planet Explorer, "Apollo 11" the Mission Explorer (curated crew + timeline), "Perseverance" routes to Mars. Includes today's APOD, Asteroid Watch (NeoWs), and space weather (DONKI).
- **🪐 Planet / 🚀 Mission Explorers** — five content sections launched with `async let`; every section loads and paints independently.
- **📸 Gallery** — APOD, Mars rovers, James Webb, Hubble, Earth (EPIC), Moon; infinite scroll, pull-to-refresh, background prefetching, two-tier (memory + disk) image cache.
- **🎬 Videos** — topic-based browsing of NASA footage with native AVPlayer streaming of the Library's MP4 renditions.
- **❤️ Favorites** — images, videos, planets, missions, rovers in Core Data.
- **⭐ AI Insights** — every interaction feeds on-device engines: favorite category, recommendations with confidence, search prediction, Swift Charts analytics, and Vision (Core ML) image similarity + classification.
- **📷 Image Lab** — a genuine legacy **Objective-C framework** (`LegacyImageFramework`) does the image processing: grayscale, sepia, blur, sharpen, edge detection, contrast, denoise, and per-channel histograms, bridged to async/await with a before/after compare slider.

## Architecture

```
SwiftUI → NavigationStack → @Observable ViewModels → Use Cases
       → Repositories → Generic actor networking → Provider plugins (NASA, Wikipedia)
       → Core Data ← insights engines (Core ML / Vision)
       → LegacyImageFramework (Objective-C)
```

- **Plugin providers**: `DataProvider` + `ProviderRegistry` — NASA is one module; an ESA/SpaceX/NOAA provider drops in without touching core code.
- **Swift 6 showcase**: actors (`HTTPClient`, `ImageCache`, `Debouncer`, `DownloadManager`, `InsightsEngine`), `async let` fan-outs, nested `withTaskGroup` hydration of 50-item search pages, cooperative cancellation, debouncing, retry with exponential backoff + jitter, `Sendable` end-to-end under `SWIFT_STRICT_CONCURRENCY = complete`.

## Getting started

```bash
brew install xcodegen   # once
xcodegen generate
open CosmosExplorer.xcodeproj
```

Requires Xcode 26 / iOS 26. Works out of the box with NASA's rate-limited `DEMO_KEY`; for real use copy `Config/Secrets.template.xcconfig` to `Config/Secrets.xcconfig` (gitignored) and paste your key from [api.nasa.gov](https://api.nasa.gov).

## Testing

43 tests (Swift Testing) cover retry logic, cancellation, debouncing, cache dedup and the disk tier, task-group ordering, Core Data repositories, the insight engines, Vision analysis, and view models over a scripted mock transport:

```bash
xcodebuild test -project CosmosExplorer.xcodeproj -scheme CosmosExplorer \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Full product requirements live in [requirements/specs.md](requirements/specs.md).
