import CoreLocation
import Foundation
import MapKit
import Observation

@Observable
@MainActor
final class FogTracker: NSObject {
    static let cellSizeMeters = 100.0

    var revealedCells: Set<FogCell> = []
    var authorizationStatus: CLAuthorizationStatus
    var lastLocation: CLLocationCoordinate2D?
    var revealColor: FogRevealColor {
        didSet { UserDefaults.standard.set(revealColor.rawValue, forKey: revealColorKey) }
    }

    private let locationManager = CLLocationManager()
    private let revealedCellsKey = "world-fog.revealed-cells"
    private let revealColorKey = "world-fog.reveal-color"
    private let earthRadiusMeters = 6_378_137.0
    private let maxMercatorLatitude = 85.05112878

    override init() {
        authorizationStatus = locationManager.authorizationStatus
        if let rawColor = UserDefaults.standard.string(forKey: revealColorKey),
           let savedColor = FogRevealColor(rawValue: rawColor) {
            revealColor = savedColor
        } else {
            revealColor = .softRed
        }
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 25
        loadRevealedCells()
    }

    func start() {
        authorizationStatus = locationManager.authorizationStatus
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            locationManager.startUpdatingLocation()
        default:
            break
        }
    }

    func overlayCells() -> [FogCellOverlay] {
        revealedCells.map { cell in
            FogCellOverlay(cell: cell, coordinate: coordinate(for: cell))
        }
    }

    private func reveal(_ coordinate: CLLocationCoordinate2D) {
        lastLocation = coordinate
        let cell = cell(for: coordinate)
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
}

extension FogTracker: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus
            if authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse {
                manager.startUpdatingLocation()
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
