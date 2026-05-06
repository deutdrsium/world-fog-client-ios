import SwiftUI

@main
struct world_fog_watchApp: App {
    @State private var tracker = WatchFogTracker()

    var body: some Scene {
        WindowGroup {
            WatchContentView()
                .environment(tracker)
        }
    }
}
