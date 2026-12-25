import CarPlay
import NavigationEngine

/// Manevra türünün Apple karşılığı. Araç bunu gösterge ekranında ve bildirimlerde simgeyle birlikte kullanır
/// (`CPManeuver.maneuverType`, iOS 17.4+).
@available(iOS 17.4, *)
extension NavigationManeuver.Kind {
    var carPlayType: CPManeuverType {
        switch self {
        case .straight: .straightAhead
        case .slightLeft: .slightLeftTurn
        case .left: .leftTurn
        case .sharpLeft: .sharpLeftTurn
        case .slightRight: .slightRightTurn
        case .right: .rightTurn
        case .sharpRight: .sharpRightTurn
        case .uTurn: .uTurn
        case .roundabout: .enterRoundabout
        case .merge: .onRamp
        case .exitLeft: .highwayOffRampLeft
        case .exitRight: .highwayOffRampRight
        case .arrive: .arriveAtDestination
        }
    }
}
