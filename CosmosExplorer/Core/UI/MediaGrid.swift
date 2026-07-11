import SwiftUI

/// Reusable two-column media grid; each cell navigates to the media detail
/// route and reports appearance so callers can drive infinite scrolling.
struct MediaGrid: View {
    let items: [SpaceMedia]
    var onItemAppear: ((SpaceMedia) -> Void)? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(items) { item in
                NavigationLink(value: AppRoute.media(item)) {
                    MediaCell(media: item)
                }
                .buttonStyle(.plain)
                .onAppear {
                    onItemAppear?(item)
                }
            }
        }
        .padding(.horizontal)
    }
}

struct MediaCell: View {
    let media: SpaceMedia

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            RemoteImage(url: media.thumbnailURL ?? media.hiResURL)
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: .topTrailing) {
                    if media.mediaType == .video {
                        Image(systemName: "play.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .shadow(radius: 3)
                            .padding(8)
                    }
                }

            Text(media.title)
                .font(.caption.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .foregroundStyle(.primary)
        }
    }
}

/// Horizontally scrolling strip of media used inside detail sections.
struct MediaStrip: View {
    let items: [SpaceMedia]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 10) {
                ForEach(items) { item in
                    NavigationLink(value: AppRoute.media(item)) {
                        RemoteImage(url: item.thumbnailURL ?? item.hiResURL)
                            .frame(width: 170, height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(alignment: .bottomLeading) {
                                Text(item.title)
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                                    .padding(6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(.black.opacity(0.45))
                                    .foregroundStyle(.white)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
}
