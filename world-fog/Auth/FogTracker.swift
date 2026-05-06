import CoreLocation
import Foundation
import MapKit
import Observation
#if os(iOS) && canImport(WatchConnectivity)
import WatchConnectivity
#endif

@Observable
@MainActor
final class FogTracker: NSObject {
    static let cellSizeMeters = 100.0

    var revealedCells: Set<FogCell> = []
    var lastLocation: CLLocationCoordinate2D?
    var isWatchConnected = false
    var revealColor: FogRevealColor {
        didSet { UserDefaults.standard.set(revealColor.rawValue, forKey: revealColorKey) }
    }

    private let revealedCellsKey = "world-fog.revealed-cells"
    private let revealColorKey = "world-fog.reveal-color"
    private let earthRadiusMeters = 6_378_137.0
    private let maxMercatorLatitude = 85.05112878

    override init() {
        if let rawColor = UserDefaults.standard.string(forKey: revealColorKey),
           let savedColor = FogRevealColor(rawValue: rawColor) {
            revealColor = savedColor
        } else {
            revealColor = .softRed
        }
        super.init()
        loadRevealedCells()
        activateWatchSession()
    }

    func start() {
        activateWatchSession()
    }

    func overlayCells() -> [FogCellOverlay] {
        revealedCells.map { cell in
            FogCellOverlay(cell: cell, coordinate: coordinate(for: cell))
        }
    }

    private func reveal(_ coordinate: CLLocationCoordinate2D) {
        lastLocation = coordinate
        let cell = cell(for: coordinate)
        reveal(cell)
    }

    private func reveal(_ cell: FogCell) {
        if revealedCells.insert(cell).inserted {
            saveRevealedCells()
        }
    }

    private func cell(for coordinate: CLLocationCoordinate2D) -> FogCell {
        let point = mercatorPoint(for: coordinate)
        return FogCell(
            x: Int(floor(point.x / Self.cellSizeMeters)),
            y: Int(floor(point.y / Self.cellSizeMeters))
        )
    }

    private func coordinate(for cell: FogCell) -> CLLocationCoordinate2D {
        coordinate(forMercatorX: (Double(cell.x) + 0.5) * Self.cellSizeMeters, y: (Double(cell.y) + 0.5) * Self.cellSizeMeters)
    }

    private func mercatorPoint(for coordinate: CLLocationCoordinate2D) -> CGPoint {
        let latitude = min(max(coordinate.latitude, -maxMercatorLatitude), maxMercatorLatitude)
        let x = earthRadiusMeters * coordinate.longitude * .pi / 180
        let y = earthRadiusMeters * log(tan(.pi / 4 + latitude * .pi / 360))
        return CGPoint(x: x, y: y)
    }

    private func coordinate(forMercatorX x: Double, y: Double) -> CLLocationCoordinate2D {
        let longitude = x / earthRadiusMeters * 180 / .pi
        let latitude = (2 * atan(exp(y / earthRadiusMeters)) - .pi / 2) * 180 / .pi
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    private func loadRevealedCells() {
        guard let data = UserDefaults.standard.data(forKey: revealedCellsKey),
              let cells = try? JSONDecoder().decode(Set<FogCell>.self, from: data) else {
            return
        }
        revealedCells = cells
    }

    private func saveRevealedCells() {
        guard let data = try? JSONEncoder().encode(revealedCells) else { return }
        UserDefaults.standard.set(data, forKey: revealedCellsKey)
    }

    private func activateWatchSession() {
#if os(iOS) && canImport(WatchConnectivity)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        if session.delegate == nil {
            session.delegate = self
        }
        if session.activationState == .notActivated {
            session.activate()
        } else {
            isWatchConnected = session.isPaired && session.isWatchAppInstalled
        }
#endif
    }

    private func revealCells(from message: [String: Any]) {
        if let cells = message["cells"] as? [[String: Int]] {
            for cell in cells {
                guard let x = cell["x"], let y = cell["y"] else { continue }
                reveal(FogCell(x: x, y: y))
            }
        } else if let x = message["x"] as? Int, let y = message["y"] as? Int {
            reveal(FogCell(x: x, y: y))
        }
    }
}

#if os(iOS) && canImport(WatchConnectivity)
extension FogTracker: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            isWatchConnected = session.isPaired && session.isWatchAppInstalled
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in
            isWatchConnected = session.isPaired && session.isWatchAppInstalled
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            revealCells(from: message)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in
            revealCells(from: userInfo)
        }
    }
}
#endif
