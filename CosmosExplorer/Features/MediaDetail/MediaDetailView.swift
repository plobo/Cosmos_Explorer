import AVKit
import SwiftUI

struct MediaDetailView: View {
    let media: SpaceMedia
    @State private var viewModel: MediaDetailViewModel
    @State private var showingShare = false

    init(container: AppContainer, media: SpaceMedia) {
        self.media = media
        _viewModel = State(initialValue: MediaDetailViewModel(media: media,
                                                              container: container))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if media.mediaType == .video {
                    videoSection
                        .padding(.horizontal)
                } else {
                    RemoteImage(url: media.bestImageURL, lowResURL: media.thumbnailURL,
                                contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(media.title)
                        .font(.title2.bold())

                    HStack(spacing: 12) {
                        if let center = media.center {
                            Label(center, systemImage: "building.2")
                        }
                        if let date = media.dateCreated {
                            Label(date.formatted(date: .abbreviated, time: .omitted),
                                  systemImage: "calendar")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    if !viewModel.aiTags.isEmpty {
                        aiTagRow
                    }

                    if let description = media.description {
                        Text(description)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                }
                .padding(.horizontal)

                actionRow
                    .padding(.horizontal)

                if media.mediaType == .image {
                    NavigationLink(value: AppRoute.imageLab(media)) {
                        Label("Analyze in Image Lab", systemImage: "wand.and.stars")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(.indigo.opacity(0.25),
                                        in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }

                if let error = viewModel.actionError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.onAppear()
        }
        .sheet(isPresented: $showingShare, onDismiss: viewModel.clearExport) {
            if let url = viewModel.exportedPDFURL ?? viewModel.downloadedFileURL {
                ActivityShareSheet(items: [url])
            }
        }
        .onChange(of: viewModel.exportedPDFURL) { _, newValue in
            if newValue != nil { showingShare = true }
        }
        .onChange(of: viewModel.downloadedFileURL) { _, newValue in
            if newValue != nil { showingShare = true }
        }
    }

    /// Native playback of the NASA-hosted MP4 rendition, with a web
    /// fallback when no streamable file is published.
    @ViewBuilder
    private var videoSection: some View {
        switch viewModel.videoURL {
        case .idle, .loading:
            ZStack {
                RemoteImage(url: media.thumbnailURL)
                ProgressView("Loading video…")
                    .padding(12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
            .frame(height: 240)
            .clipShape(RoundedRectangle(cornerRadius: 16))

        case .loaded(let url):
            InlineVideoPlayer(url: url)
                .frame(height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 16))

        case .failed:
            VStack(spacing: 10) {
                RemoteImage(url: media.thumbnailURL)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                if let webURL = URL(string: "https://images.nasa.gov/details/\(media.id)") {
                    Link(destination: webURL) {
                        Label("Watch on images.nasa.gov", systemImage: "play.rectangle.on.rectangle")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(.indigo.opacity(0.25),
                                        in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    /// On-device Core ML classification chips.
    private var aiTagRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.indigo)
                ForEach(viewModel.aiTags) { tag in
                    Text("\(tag.label) \(Int(tag.confidence * 100))%")
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.indigo.opacity(0.2), in: Capsule())
                }
            }
        }
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {
                Task { await viewModel.toggleFavorite() }
            } label: {
                Label(viewModel.isFavorite ? "Saved" : "Favorite",
                      systemImage: viewModel.isFavorite ? "heart.fill" : "heart")
            }
            .buttonStyle(.bordered)

            if let shareURL = media.bestImageURL {
                ShareLink(item: shareURL) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)
            }

            Button {
                Task { await viewModel.download() }
            } label: {
                if let progress = viewModel.downloadProgress {
                    ProgressView(value: progress)
                        .frame(width: 60)
                } else {
                    Label("Save", systemImage: "arrow.down.circle")
                }
            }
            .buttonStyle(.bordered)

            Button {
                Task { await viewModel.exportPDF() }
            } label: {
                Label("PDF", systemImage: "doc.richtext")
            }
            .buttonStyle(.bordered)
        }
        .font(.subheadline)
    }
}
