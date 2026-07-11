import SwiftUI

/// Async image view backed by `ImageCache`, with progressive loading:
/// a low-res thumbnail is shown immediately (if available) while the
/// high-resolution asset downloads, then swapped in place.
struct RemoteImage: View {
    let url: URL?
    var lowResURL: URL? = nil
    var contentMode: ContentMode = .fill

    @State private var image: UIImage?
    @State private var showingLowRes = false
    @State private var failed = false

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .overlay(alignment: .bottomTrailing) {
                        if showingLowRes {
                            ProgressView()
                                .controlSize(.mini)
                                .padding(6)
                        }
                    }
            } else if failed {
                ZStack {
                    Rectangle().fill(.quaternary)
                    Image(systemName: "photo.badge.exclamationmark")
                        .foregroundStyle(.secondary)
                }
            } else {
                ShimmerView()
            }
        }
        .task(id: url) {
            await load()
        }
    }

    private func load() async {
        image = nil
        failed = false
        guard let url else {
            failed = true
            return
        }

        // Progressive: paint the thumbnail first if we have one.
        if let lowResURL, lowResURL != url {
            if let thumb = try? await ImageCache.shared.image(for: lowResURL),
               !Task.isCancelled, image == nil {
                image = thumb
                showingLowRes = true
            }
        }

        do {
            let full = try await ImageCache.shared.image(for: url)
            guard !Task.isCancelled else { return }
            image = full
            showingLowRes = false
        } catch is CancellationError {
            // superseded; keep whatever is on screen
        } catch {
            if image == nil { failed = true }
            showingLowRes = false
        }
    }
}
