import AVFoundation
import SwiftUI

/// 操作の部品が付かない、動画だけの面。四隅をたたけるよう、触っても何もしない。
struct PlayerSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerView {
        let view = PlayerLayerView()
        view.isUserInteractionEnabled = false
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerLayerView, context: Context) {
        view.playerLayer.player = player
    }

    final class PlayerLayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }

        var playerLayer: AVPlayerLayer {
            guard let layer = layer as? AVPlayerLayer else { fatalError("layerClass は AVPlayerLayer") }
            return layer
        }
    }
}
