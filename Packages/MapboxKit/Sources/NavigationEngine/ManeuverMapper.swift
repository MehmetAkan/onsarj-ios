import MapboxDirections

/// SDK'nın görsel talimatı → `NavigationManeuver`. Manevra türü önceliklidir (varış, döner kavşak, şerit birleşme,
/// çıkış); diğerlerinde yön belirler.
enum ManeuverMapper {
    static func maneuver(from banner: VisualInstructionBanner, distanceMeters: Double) -> NavigationManeuver {
        let instruction = banner.primaryInstruction
        return NavigationManeuver(
            kind: kind(type: instruction.maneuverType, direction: instruction.maneuverDirection),
            text: instruction.text ?? "", distanceMeters: max(0, distanceMeters))
    }

    static func kind(type: ManeuverType?, direction: ManeuverDirection?) -> NavigationManeuver.Kind {
        if let type, let kind = byType[type] { return kind }
        if type == .takeOffRamp {
            return [.left, .slightLeft, .sharpLeft].contains(direction) ? .exitLeft : .exitRight
        }
        return direction.flatMap { byDirection[$0] } ?? .straight
    }

    private static let byType: [ManeuverType: NavigationManeuver.Kind] = [
        .arrive: .arrive, .takeRoundabout: .roundabout, .takeRotary: .roundabout, .turnAtRoundabout: .roundabout,
        .exitRoundabout: .roundabout, .exitRotary: .roundabout, .merge: .merge,
    ]

    private static let byDirection: [ManeuverDirection: NavigationManeuver.Kind] = [
        .sharpRight: .sharpRight, .right: .right, .slightRight: .slightRight, .straightAhead: .straight,
        .slightLeft: .slightLeft, .left: .left, .sharpLeft: .sharpLeft, .uTurn: .uTurn,
    ]
}
