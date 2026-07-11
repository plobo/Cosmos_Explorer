import AVKit
import SwiftUI

/// Thin AVPlayer wrapper that owns the player's lifecycle: created when
/// the view appears, paused when it leaves the screen.
struct InlineVideoPlayer: View {
    let url: URL

    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .onAppear {
                if player == nil {
                    player = AVPlayer(url: url)
                }
            }
            .onDisappear {
                player?.pause()
            }
    }
}
