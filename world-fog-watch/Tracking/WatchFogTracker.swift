import CoreLocation
import Foundation
import Observation
import WatchConnectivity

@Observable
@MainActor
final class WatchFogTracker: NSObject {
    var isTracking = false
    var sentCellCount = 0
    var authorizationStatus: CLAuthorizationStatus
    var lastCell: WatchFogCell?

    private let locationManager = CLLocationManager()
    private var revealedCells: Set<WatchFogCell> = []

    override init() {
        authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        locationManager.distanceFilter = 30
        activateSession()
    }

    func start() {
        authorizationStatus = locationManager.authorizationStatus
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            isTracking = true
            locationManager.startUpdatingLocation()
        default:
            isTracking = false
        }
    }

    func stop() {
        isTracking = false
        locationManager.stopUpdatingLocation()
    }

    private func reveal(_ coordinate: CLLocationCoordinate2D) {
        let cell = WatchFogGrid.cell(for: coordinate)
        lastCell = cell
        guard revealedCells.insert(cell).inserted else { return }
        sentCellCount = revealedCells.count
        send(cell)
    }

    private func send(_ cell: WatchFogCell) {
        let payload: [String: Any] = ["x": cell.x, "y": cell.y]
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        if session.activationState != .activated {
            session.activate()
        }
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { _ in
                session.transferUserInfo(payload)
            }
        } else {
            session.transferUserInfo(payload)
        }
    }

    private func activateSession() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }
}

extension WatchFogTracker: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            if authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse {
                start()
            } else {
                isTracking = false
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            reveal(location.coordinate)
        }
    }
}

extension WatchFogTracker: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
}
