import MapboxDirections
import Testing

@testable import NavigationEngine

/// Yön kartının ek bilgi satırı: yalnızca motorun verdiği veriden çıkar.
@Suite("Yön kartı ek bilgisi")
struct ManeuverNoteTests {
    @Test(
        "Varışta hedefin yanı yazılır",
        arguments: [
            (ManeuverDirection.left, NavigationManeuver.Side.left), (.slightLeft, .left), (.right, .right),
            (.sharpRight, .right),
        ])
    func arrivalSide(direction: ManeuverDirection, side: NavigationManeuver.Side) {
        #expect(ManeuverMapper.note(kind: .arrive, direction: direction, progress: nil) == .arrivalSide(side))
    }

    @Test("Varışta yön belli değilse satır yok")
    func arrivalStraight() {
        #expect(ManeuverMapper.note(kind: .arrive, direction: .straightAhead, progress: nil) == nil)
        #expect(ManeuverMapper.note(kind: .arrive, direction: nil, progress: nil) == nil)
    }

    @Test("İlerleme yokken çıkış ve ardından gelen manevra uydurulmaz")
    func noProgress() {
        #expect(ManeuverMapper.note(kind: .roundabout, direction: .right, progress: nil) == nil)
        #expect(ManeuverMapper.note(kind: .left, direction: .left, progress: nil) == nil)
    }
}
