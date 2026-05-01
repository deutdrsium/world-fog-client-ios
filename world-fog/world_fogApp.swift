import SwiftUI

@main
struct world_fogApp: App {
    @State private var authViewModel = AuthViewModel()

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
            .task { await authViewModel.restoreSession() }
        }
    }
}
