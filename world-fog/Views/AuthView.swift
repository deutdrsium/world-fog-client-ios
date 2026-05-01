import SwiftUI

struct AuthView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @State private var showRegisterSheet = false

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Logo + title
                VStack(spacing: 16) {
                    Image(systemName: "globe.europe.africa.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(.primary)

                    Text("世界迷雾")
                        .font(.largeTitle.bold())

                    Text("World Fog")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Actions
                VStack(spacing: 16) {
                    Button {
                        Task { await authViewModel.signIn() }
                    } label: {
                        Label("使用 Passkey 登录", systemImage: "person.badge.key.fill")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(authViewModel.isLoading)

                    Button("还没有账户？注册") {
                        showRegisterSheet = true
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }

            if authViewModel.isLoading {
                Color.black.opacity(0.2).ignoresSafeArea()
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
            }
        }
        .alert("登录失败", isPresented: Binding(
            get: { authViewModel.errorMessage != nil },
            set: { if !$0 { authViewModel.errorMessage = nil } }
        )) {
            Button("确定", role: .cancel) { authViewModel.errorMessage = nil }
        } message: {
            Text(authViewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $showRegisterSheet) {
            RegisterSheet()
        }
    }
}

// MARK: - Register Sheet

private struct RegisterSheet: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var displayName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("你的名字", text: $displayName)
                        .textContentType(.name)
                        .autocorrectionDisabled()
                } header: {
                    Text("显示名称")
                } footer: {
                    Text("这个名字将显示在你的账户中。")
                }
            }
            .navigationTitle("创建账户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("继续") {
                        Task {
                            await authViewModel.register(displayName: displayName)
                            if authViewModel.isAuthenticated { dismiss() }
                        }
                    }
                    .disabled(displayName.trimmingCharacters(in: .whitespaces).isEmpty || authViewModel.isLoading)
                }
            }
            .overlay {
                if authViewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.ultraThinMaterial)
                }
            }
        }
        .alert("注册失败", isPresented: Binding(
            get: { authViewModel.errorMessage != nil },
            set: { if !$0 { authViewModel.errorMessage = nil } }
        )) {
            Button("确定", role: .cancel) { authViewModel.errorMessage = nil }
        } message: {
            Text(authViewModel.errorMessage ?? "")
        }
    }
}
