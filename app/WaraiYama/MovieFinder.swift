import AVFoundation
import Photos

/// 前に見た動画を開けなかった理由。
enum MovieMissing: Error, Equatable {
    case notAllowed
    case gone
    /// 一部の写真だけを許可しているので、消えたのか、許可の外なのかが分からない。
    case goneOrNotShared
    case changed
    case unreadable

    var message: String {
        switch self {
        case .notAllowed: "写真アプリを読むことが許可されていない。設定で「写真」を許可すると開ける。"
        case .gone: "元の動画が、写真アプリから消えている。"
        case .goneOrNotShared: "元の動画が見つからない。写真アプリから消えたか、このアプリに許可した写真に入っていない。"
        case .changed: "元の動画の長さが、見たときと変わっている。もう一度みんなで見てください。"
        case .unreadable: "元の動画を読みこめなかった。もう一度ためしてください。"
        }
    }

    /// 設定を変えれば開けるかもしれないとき。
    var canFixInSettings: Bool { self == .notAllowed || self == .goneOrNotShared }
}

/// 前に見た動画を写真アプリから探し、写しを作る。元の動画は読むだけ。
enum MovieFinder {
    static func takeOut(_ movieID: String?, duration: Double) async throws(MovieMissing) -> URL {
        guard let movieID else { throw .gone }
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard status == .authorized || status == .limited else { throw .notAllowed }
        guard let movie = PHAsset.fetchAssets(withLocalIdentifiers: [movieID], options: nil).firstObject else {
            throw status == .limited ? .goneOrNotShared : .gone
        }
        // 写真アプリで直した動画なら、選んだときと同じく直したあとのほうを使う。
        let files = PHAssetResource.assetResources(for: movie)
        guard let file = files.first(where: { $0.type == .fullSizeVideo }) ?? files.first(where: { $0.type == .video }) else {
            throw .unreadable
        }
        let options = PHAssetResourceRequestOptions()
        // 動画が iCloud にしか無いときは、写真アプリの仕組みで iPad に取りよせる。
        options.isNetworkAccessAllowed = true
        let copy: URL
        let length: Double
        do {
            copy = try MovieShelf.newFile(type: (file.originalFilename as NSString).pathExtension)
            try await PHAssetResourceManager.default().writeData(for: file, toFile: copy, options: options)
            length = try await AVURLAsset(url: copy).load(.duration).seconds
        } catch {
            throw .unreadable
        }
        // 長さが違うと、笑ったところがずれてしまう。
        guard abs(length - duration) < 1 else { throw .changed }
        return copy
    }
}
