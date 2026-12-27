import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// 写真アプリで選んだ動画。写しを使うので、元の動画には触らない。
struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            PickedMovie(url: try MovieShelf.takeIn(received.file))
        }
    }
}

/// 見ている間だけ動画の写しを置く場所。
enum MovieShelf {
    private static var folder: URL {
        FileManager.default.temporaryDirectory.appending(path: "movies", directoryHint: .isDirectory)
    }

    static func takeIn(_ file: URL) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copy = folder.appending(path: UUID().uuidString).appendingPathExtension(file.pathExtension)
        try FileManager.default.copyItem(at: file, to: copy)
        return copy
    }

    /// 動画を新しく書き出す場所。
    static func newFile(type: String = "mov") throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: UUID().uuidString).appendingPathExtension(type)
    }

    /// 使い終わった写しを消す。
    static func clear() {
        try? FileManager.default.removeItem(at: folder)
    }
}
