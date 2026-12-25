import Foundation
import MapboxDirections

/// SDK'nın görsel talimatı → `NavigationManeuver`. Manevra türü önceliklidir (varış, döner kavşak, şerit birleşme,
/// çıkış); diğerlerinde yön belirler.
enum ManeuverMapper {
    /// Yol adı ve ek bilgi, manevradan sonra girilen yoldan (SDK'nın sıradaki adımı) okunur.
    static func maneuver(
        from banner: VisualInstructionBanner, progress: NavigationTracker.Progress?
    ) -> NavigationManeuver {
        let instruction = banner.primaryInstruction
        let kind = kind(type: instruction.maneuverType, direction: instruction.maneuverDirection)
        let road = progress?.upcomingStep
        return NavigationManeuver(
            kind: kind,
            text: instruction.text ?? "",
            roadName: RoadNameAbbreviation.roadName(names: road?.names, codes: road?.codes),
            note: note(kind: kind, direction: instruction.maneuverDirection, progress: progress),
            distanceMeters: max(0, progress?.stepDistanceRemaining ?? 0))
    }

    /// Yön kartının ek bilgi satırı; öncelik sırası: dönel kavşak çıkışı, hedefin yolun hangi yanında olduğu,
    /// hemen ardından gelen manevra. Hiçbiri yoksa satır görünmez.
    static func note(
        kind: NavigationManeuver.Kind, direction: ManeuverDirection?, progress: NavigationTracker.Progress?
    ) -> NavigationManeuver.Note? {
        if kind == .roundabout, let exit = progress?.upcomingStep?.exitIndex, exit > 0 {
            return .roundaboutExit(exit)
        }
        if kind == .arrive {
            if [.left, .slightLeft, .sharpLeft].contains(direction) { return .arrivalSide(.left) }
            if [.right, .slightRight, .sharpRight].contains(direction) { return .arrivalSide(.right) }
            return nil
        }
        guard let progress, let next = progress.followOnStep, let between = progress.upcomingStep,
            progress.stepDurationRemaining <= linkedManeuverInterval,
            between.expectedTravelTime <= linkedManeuverInterval
        else { return nil }
        return .then(self.kind(type: next.maneuverType, direction: next.maneuverDirection))
    }

    /// İki manevra bu süreden (saniye) yakınsa ikincisi "hemen ardından" diye önceden gösterilir. Mapbox'ın kendi
    /// arayüzündeki eşik (15 sn uyarı aralığı × 1,2) ile aynıdır.
    static let linkedManeuverInterval: TimeInterval = 18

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
