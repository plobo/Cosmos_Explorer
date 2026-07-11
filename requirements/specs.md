# 🚀 Cosmos AI Explorer — Product Requirements

A production-quality SwiftUI application demonstrating **Swift 6 Concurrency**, **Clean Architecture**, **Objective-C interoperability**, **Core ML**, and **NASA APIs**.

> This shouldn't feel like a demo app — it should feel like something NASA could publish.

## Architecture

```
SwiftUI
  ↓ NavigationStack
  ↓ @Observable ViewModels
  ↓ Use Cases
  ↓ Repositories
  ↓ Generic Networking
  ↓ NASA APIs
  ↓ Core Data
  ↓ Core ML
  ↓ Objective-C Framework
```

## Main Features

### 🚀 Explore — Universal Search

Search terms: Mars, Jupiter, Saturn, Moon, Apollo, Artemis, Hubble, James Webb, ISS, Perseverance.

Search results should intelligently determine what the user is looking for (planet, mission, rover, astronaut, etc.).

### 🪐 Planet Explorer

```
Search "Mars" → Search NASA → Get Planet Information → Launch Parallel APIs (async let)
  ├─ Images
  ├─ Videos
  ├─ Mars Rover Photos
  ├─ Earth Observatory
  └─ Wikipedia Summary
```

Everything loads independently.

### 🚀 Mission Explorer

```
Search "Apollo 11" → Mission Details → Parallel
  ├─ Mission Images
  ├─ Mission Videos
  ├─ Astronauts
  ├─ Timeline
  ├─ Related Missions
  └─ Articles
```

### 📸 NASA Gallery

Browse: Astronomy Picture of the Day, Mars Rover, James Webb, Hubble, Earth, Moon.

- Infinite scrolling
- Lazy loading
- Image prefetching
- Disk cache

### ❤️ Favorites

Save images, missions, planets, rovers. Stored in **Core Data**.

### ⭐ AI Insights (Core ML)

Every interaction is stored: `Search → Core Data → Core ML → Insights`.

- **Favorite Category** — e.g. Moon, Mars, Mars, Mars → favorite: Mars
- **Recommendation Engine** — viewed Apollo, Artemis, ISS → recommend Voyager
- **Search Prediction** — Mars, Curiosity, Perseverance → suggest Ingenuity Helicopter
- **Image Similarity** — select two NASA images; Core ML predicts similarity, object category, scene type
- **User Analytics (Swift Charts)** — search frequency, favorite planets, favorite missions, most viewed images, daily usage, monthly activity, recommendation confidence

### 📷 Legacy Objective-C Framework

This becomes an actual feature. Framework: **LegacyImageFramework**.

Capabilities: Resize, Crop, Rotate, Contrast, Sharpen, Blur, Grayscale, Sepia, Histogram, Edge Detection, Compression, Noise Reduction.

```
SwiftUI → Bridge → Objective-C → UIImage → Enhanced NASA Image
```

**Image Analysis Screen** — pick any NASA image, apply Grayscale / Edge Detection / Histogram / Sharpen / Blur, and compare **Before ↓ After**.

This demonstrates Objective-C interoperability in a meaningful way.

## NASA APIs

Several NASA APIs create both sequential and parallel request flows.

1. **NASA Image & Video Library** — primary search API. Search "Mars" returns images, videos, collections.
2. **APOD** — Astronomy Picture of the Day, daily featured image.
3. **Mars Rover Photos** — Curiosity, Opportunity, Spirit, Perseverance. Search by rover, sol, Earth date.
4. **EPIC** — Earth imagery.
5. **Earth API** — satellite imagery.
6. **Near Earth Objects** — asteroids: risk, diameter, velocity, closest approach.
7. **DONKI** — space weather: solar flares, geomagnetic storms, coronal mass ejections.

## Swift Concurrency Showcase

**Scenario 1**

```
Search "Mars" → NASA Search → returns Asset IDs → launch
  async let metadata
  async let images
  async let videos
  async let relatedCollections
  async let earthImages
```

**Scenario 2**

Search returns 50 images → use `withThrowingTaskGroup`; each task downloads thumbnail, high-resolution image, metadata, keywords. This demonstrates nested structured concurrency.

## Swift 6 Features (explicit showcase)

- ✅ async/await
- ✅ async let
- ✅ Task Groups
- ✅ Actors
- ✅ Sendable
- ✅ MainActor
- ✅ Task cancellation
- ✅ Debouncing
- ✅ Retry logic
- ✅ Generic networking
- ✅ Async image loading
- ✅ Progressive loading

## Advanced Features

- Offline image cache
- Pull to refresh
- Infinite scrolling
- Background image prefetching
- Search suggestions
- Recently viewed
- Image download manager
- PDF generation
- Share sheet

## Testing

- Unit tests
- Mock API client
- Mock repository
- ViewModel tests
- Concurrency tests
- Actor tests
- Image cache tests
- Retry logic tests
- Cancellation tests

## Why this will impress interviewers

This project demonstrates multiple generations of iOS development in a single cohesive application:

- Modern SwiftUI for the user interface.
- Swift 6 structured concurrency with realistic parallel and dependent API workflows.
- Objective-C interoperability through a genuine image-processing framework rather than a trivial wrapper.
- Core Data and Core ML working together to provide personalized insights instead of static demos.
- Production architecture with dependency injection, repositories, actors, testing, and clean separation of concerns.

It lets you discuss not only *how* you implemented features, but *why* you chose particular concurrency patterns and architectural boundaries — the level of discussion expected in Senior and Staff iOS interviews.

## Plugin-Based Architecture (differentiator)

Build "Cosmos AI Explorer" with a plugin-based architecture: NASA APIs become just one module, and the networking, repositories, caching, and UI components are generic enough that ESA, SpaceX, or NOAA data providers could later be added without changing the app's core architecture. That demonstrates extensibility and system design thinking that Staff-level interviewers appreciate.
