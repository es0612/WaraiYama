import SwiftUI

struct ContentView: View {
    var body: some View {
        MountainView(mountain: .sample)
    }
}

#if DEBUG
#Preview {
    ContentView()
}
#endif
