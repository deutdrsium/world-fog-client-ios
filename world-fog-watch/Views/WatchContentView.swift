import CoreLocation
import SwiftUI

struct WatchContentView: View {
    @Environment(WatchFogTracker.self) private var tracker

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: tracker.isTracking ? "location.fill" : "location")
                .font(.title2)
                .foregroundStyle(tracker.isTracking ? .red : .secondary)

            Text(tracker.isTracking ? "正在点亮" : statusText)
                .font(.headline)

            Text("\(tracker.sentCellCount) 个区块")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button(tracker.isTracking ? "暂停" : "开始") {
                if tracker.isTracking {
                    tracker.stop()
                } else {
                    tracker.start()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .onAppear {
            tracker.start()
        }
    }

    private var statusText: String {
        switch tracker.authorizationStatus {
        case .denied, .restricted:
            return "需要定位权限"
        case .notDetermined:
            return "等待授权"
        default:
            return "已暂停"
        }
    }
}
