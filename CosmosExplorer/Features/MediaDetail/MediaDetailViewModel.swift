import Foundation
import Observation
import UIKit

/// Detail screen for any media asset: favorite, share, download, PDF
/// export, on-device AI tags, and the gateway into the Image Lab.
@MainActor
@Observable
final class MediaDetailViewModel {
    let media: SpaceMedia

    private(set) var isFavorite = false
    private(set) var aiTags: [ImageClassification] = []
    private(set) var downloadProgress: Double?
    private(set) var downloadedFileURL: URL?
    private(set) var exportedPDFURL: URL?
    private(set) var actionError: String?
    /// Streamable MP4 for video assets; `.failed` falls back to a web link.
    private(set) var videoURL: LoadState<URL> = .idle

    private let favorites: FavoritesUseCase
    private let interactions: any InteractionRecording
    private let analysis: ImageAnalysisService
    private let imageLibrary: NASAImageLibraryService

    init(media: SpaceMedia, container: AppContainer) {
        self.media = media
        self.favorites = container.favoritesUseCase
        self.interactions = container.interactionRepository
        self.analysis = container.imageAnalysis
        self.imageLibrary = container.nasa.imageLibrary
    }

    func onAppear() async {
        isFavorite = await favorites.isFavorite(id: media.id)

        if media.mediaType == .video, case .idle = videoURL {
            await resolveVideo()
        }

        try? await interactions.recordViewed(
            RecentItemRecord(id: media.id, title: media.title,
                             imageURL: media.thumbnailURL, timestamp: .now)
        )
        try? await interactions.record(
            InteractionRecord(kind: .view, subject: media.title,
                              category: media.inferredCategory)
        )

        // On-device Core ML tagging once the image is available.
        if media.mediaType == .image, let url = media.bestImageURL,
           let image = try? await ImageCache.shared.image(for: url) {
            aiTags = (try? await analysis.classify(image, limit: 5)) ?? []
        }
    }

    private func resolveVideo() async {
        videoURL = .loading
        do {
            if let url = try await imageLibrary.videoURL(for: media.id) {
                videoURL = .loaded(url)
            } else {
                videoURL = .failed("No streamable rendition published for this asset.")
            }
        } catch is CancellationError {
            videoURL = .idle
        } catch {
            videoURL = .failed(error.localizedDescription)
        }
    }

    func toggleFavorite() async {
        let record = FavoriteRecord(media: media, category: media.inferredCategory)
        do {
            isFavorite = try await favorites.toggle(record)
        } catch {
            actionError = error.localizedDescription
        }
    }

    func download() async {
        guard let url = media.bestImageURL, downloadProgress == nil else { return }
        downloadProgress = 0
        do {
            let fileURL = try await DownloadManager.shared.download(from: url) { progress in
                Task { @MainActor [weak self] in
                    self?.downloadProgress = progress.fractionCompleted
                }
            }
            downloadedFileURL = fileURL
        } catch {
            actionError = error.localizedDescription
        }
        downloadProgress = nil
    }

    func exportPDF() async {
        guard let url = media.bestImageURL else { return }
        do {
            let image = try await ImageCache.shared.image(for: url)
            let details: [(String, String)] = [
                ("Asset ID", media.id),
                ("Center", media.center ?? "NASA"),
                ("Captured", media.dateCreated?.formatted(date: .long, time: .omitted) ?? "Unknown"),
                ("Keywords", media.keywords.prefix(6).joined(separator: ", ")),
                ("AI Tags", aiTags.map(\.label).joined(separator: ", ")),
            ]
            let data = PDFGenerator.makePDF(
                title: media.title,
                subtitle: media.description.map { String($0.prefix(240)) },
                image: image,
                details: details
            )
            let fileURL = FileManager.default.temporaryDirectory
                .appending(path: "\(media.id).pdf")
            try data.write(to: fileURL, options: .atomic)
            exportedPDFURL = fileURL
        } catch {
            actionError = error.localizedDescription
        }
    }

    func clearExport() {
        exportedPDFURL = nil
        downloadedFileURL = nil
    }
}
