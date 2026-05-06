import SwiftUI

@main
struct world_fogApp: App {
    @State private var authViewModel = AuthViewModel()
    @State private var fogTracker = FogTracker()

    var body: some Scene {
        WindowGroup {
            Group {
                if authViewModel.isAuthenticated {
                    HomeView()
                } else {
                    AuthView()
                }
            }
            .environment(authViewModel)
            .environment(fogTracker)
            .task { await authViewModel.restoreSession() }
        }
    }
}
