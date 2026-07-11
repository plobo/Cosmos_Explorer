import SwiftUI

/// Renders one independently loading section of a detail screen based on
/// its `LoadState`, so `async let` fan-outs paint as each branch completes.
struct SectionContainer<Value: Sendable, Content: View>: View {
    let title: String
    let state: LoadState<Value>
    @ViewBuilder let content: (Value) -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.bold())
                .padding(.horizontal)

            switch state {
            case .idle:
                EmptyView()
            case .loading:
                ShimmerView()
                    .frame(height: 140)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            case .loaded(let value):
                content(value)
            }
        }
    }
}
