import SwiftData
import SwiftUI

@main
struct WaraiYamaApp: App {
    init() {
        // 前に見ている途中で終わったときの、動画の写しを残さない。
        MovieShelf.clear()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Gathering.self)
    }
}
