import MapKit
import SwiftUI

struct HomeView: View {
    var body: some View {
        TabView {
            MainMapView()
                .tabItem {
                    Label("主页", systemImage: "map")
                }

            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gearshape")
                }
        }
    }
}

private struct MainMapView: View {
    @Environment(FogTracker.self) private var fogTracker
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
            span: MKCoordinateSpan(latitudeDelta: 0.18, longitudeDelta: 0.18)
        )
    )

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition, interactionModes: [.pan, .zoom, .rotate, .pitch]) {
                UserAnnotation()

                ForEach(fogTracker.overlayCells()) { overlay in
                    MapCircle(center: overlay.coordinate, radius: FogTracker.cellSizeMeters * 0.72)
                        .foregroundStyle(fogTracker.revealColor.color)
                        .stroke(.red.opacity(0.35), lineWidth: fogTracker.revealColor == .softRed ? 0.5 : 0)
                }
            }
                .mapStyle(.standard(elevation: .realistic))
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
                .ignoresSafeArea(edges: .top)
                .navigationTitle("主页")
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                    fogTracker.start()
                }
        }
    }
}

private struct SettingsView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @Environment(FogTracker.self) private var fogTracker

    var body: some View {
        @Bindable var fogTracker = fogTracker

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

                Section("地图") {
                    Picker("点亮颜色", selection: $fogTracker.revealColor) {
                        ForEach(FogRevealColor.allCases) { color in
                            Text(color.title).tag(color)
                        }
                    }

                    LabeledContent("已点亮区块", value: "\(fogTracker.revealedCells.count)")

                    if fogTracker.isWatchConnected {
                        Text("Apple Watch 正在负责记录走过的地区。")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("未检测到已安装的 Apple Watch App，手机端仅显示已同步区块。")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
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
