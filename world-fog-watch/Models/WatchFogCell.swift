import CoreLocation
import Foundation

struct WatchFogCell: Hashable, Codable {
    let x: Int
    let y: Int
}

enum WatchFogGrid {
    static let cellSizeMeters = 100.0
    private static let earthRadiusMeters = 6_378_137.0
    private static let maxMercatorLatitude = 85.05112878

    static func cell(for coordinate: CLLocationCoordinate2D) -> WatchFogCell {
        let latitude = min(max(coordinate.latitude, -maxMercatorLatitude), maxMercatorLatitude)
        let x = earthRadiusMeters * coordinate.longitude * .pi / 180
        let y = earthRadiusMeters * log(tan(.pi / 4 + latitude * .pi / 360))
        return WatchFogCell(
            x: Int(floor(x / cellSizeMeters)),
            y: Int(floor(y / cellSizeMeters))
        )
    }
}
