import SwiftUI

struct HomeView: View {
    @Environment(AuthViewModel.self) private var authViewModel

    var body: some View {
        NavigationStack {
            List {
                if let user = authViewModel.currentUser {
                    Section("账户信息") {
                        LabeledContent("显示名称", value: user.displayName)
                        LabeledContent("Passkey 数量", value: "\(user.credentialCount)")
                        LabeledContent("用户 ID") {
                            Text(user.userId)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("世界迷雾")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("退出登录", role: .destructive) {
                        authViewModel.signOut()
                    }
                }
            }
        }
    }
}
