import CoreLocation
import Foundation
import SwiftUI

struct FogCell: Identifiable, Hashable, Codable {
    let x: Int
    let y: Int

    var id: String { "\(x):\(y)" }
}

struct FogCellOverlay: Identifiable {
    let cell: FogCell
    let coordinate: CLLocationCoordinate2D

    var id: String { cell.id }
}

enum FogRevealColor: String, CaseIterable, Identifiable {
    case softRed
    case amber
    case green
    case blue

    var id: String { rawValue }

    var title: String {
        switch self {
        case .softRed: return "淡红色"
        case .amber: return "琥珀色"
        case .green: return "绿色"
        case .blue: return "蓝色"
        }
    }

    var color: Color {
        switch self {
        case .softRed: return .red.opacity(0.28)
        case .amber: return .orange.opacity(0.28)
        case .green: return .green.opacity(0.26)
        case .blue: return .blue.opacity(0.26)
        }
    }
}
