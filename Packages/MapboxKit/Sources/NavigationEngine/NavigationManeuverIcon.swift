import DesignSystem

/// Manevra türünün simgesi. Telefondaki manevra bandı ve araç ekranındaki manevra kartı aynı simgeyi kullanır; tablo
/// tek yerde durur. Simgesi olmayan türler en yakın yönün simgesini alır (keskin dönüş dönüşün, çıkış hafif dönüşün).
extension NavigationManeuver.Kind {
    public var icon: AppIcon {
        switch self {
        case .straight: .maneuverStraight
        case .slightLeft, .exitLeft: .maneuverSlightLeft
        case .left, .sharpLeft: .maneuverLeft
        case .slightRight, .exitRight: .maneuverSlightRight
        case .right, .sharpRight: .maneuverRight
        case .uTurn: .maneuverUTurn
        case .roundabout: .maneuverRoundabout
        case .merge: .maneuverMerge
        case .arrive: .routeDestination
        }
    }
}
