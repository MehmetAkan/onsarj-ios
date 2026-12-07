import Foundation
import OnsarjDomain
import Testing

@Suite("RouteDraft değişmezleri")
struct RouteDraftTests {
    private static func place(_ name: String) -> RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: 37, longitude: 35)))
    }

    private let here = RoutePoint(kind: .currentLocation)
    private let karaman = Self.place("Karaman")
    private let adana = Self.place("Adana")
    private let gaziantep = Self.place("Gaziantep")

    private func names(_ draft: RouteDraft) -> [String] {
        draft.points.map { $0.displayName ?? "konum" }
    }

    @Test("En az iki nokta gerekir")
    func requiresTwoPoints() {
        #expect(RouteDraft(points: []) == nil)
        #expect(RouteDraft(points: [gaziantep]) == nil)
        #expect(RouteDraft(points: [here, gaziantep]) != nil)
    }

    @Test("Kullanıcının konumu en çok bir kez bulunur")
    func singleCurrentLocation() throws {
        #expect(RouteDraft(points: [here, RoutePoint(kind: .currentLocation)]) == nil)
        #expect(RouteDraft(fromCurrentLocationTo: RoutePoint(kind: .currentLocation)) == nil)

        var draft = try #require(RouteDraft(points: [here, gaziantep]))
        let applied1 = draft.insertStop(RoutePoint(kind: .currentLocation))
        #expect(!applied1)
        let applied2 = draft.replace(gaziantep.id, with: RoutePoint(kind: .currentLocation))
        #expect(!applied2)
        #expect(names(draft) == ["konum", "Gaziantep"])

        // Konumun kendi yerine yeniden konum koymak değişmezi bozmaz.
        let applied3 = draft.replace(here.id, with: RoutePoint(kind: .currentLocation))
        #expect(applied3)
    }

    @Test("Durak hedeften hemen önceye eklenir")
    func insertBeforeDestination() throws {
        var draft = try #require(RouteDraft(fromCurrentLocationTo: gaziantep))
        let applied4 = draft.insertStop(karaman)
        #expect(applied4)
        let applied5 = draft.insertStop(adana)
        #expect(applied5)
        #expect(names(draft) == ["konum", "Karaman", "Adana", "Gaziantep"])
        #expect(draft.destination.id == gaziantep.id)
    }

    @Test("Kaldırma: iki nokta kalınca yapılmaz")
    func removeKeepsTwo() throws {
        var draft = try #require(RouteDraft(points: [here, karaman, gaziantep]))
        #expect(draft.canRemovePoints)
        let applied6 = draft.remove(karaman.id)
        #expect(applied6)
        #expect(names(draft) == ["konum", "Gaziantep"])
        #expect(!draft.canRemovePoints)
        let applied7 = draft.remove(gaziantep.id)
        #expect(!applied7)
        #expect(names(draft) == ["konum", "Gaziantep"])
    }

    @Test("Ters çevirme sırayı tersine çevirir, noktaları korur")
    func reverse() throws {
        let draft = try #require(RouteDraft(points: [here, karaman, gaziantep]))
        let reversed = draft.reversed()
        #expect(names(reversed) == ["Gaziantep", "Karaman", "konum"])
        #expect(reversed.reversed() == draft)
    }

    @Test(
        "Taşıma SwiftUI onMove anlamındadır",
        arguments: [
            (IndexSet(integer: 0), 3, ["Karaman", "Adana", "konum"]),
            (IndexSet(integer: 2), 0, ["Adana", "konum", "Karaman"]),
            (IndexSet(integer: 1), 3, ["konum", "Adana", "Karaman"]),
            (IndexSet(integer: 1), 1, ["konum", "Karaman", "Adana"]),
        ])
    func move(source: IndexSet, destination: Int, expected: [String]) throws {
        var draft = try #require(RouteDraft(points: [here, karaman, adana]))
        let applied8 = draft.move(fromOffsets: source, toOffset: destination)
        #expect(applied8)
        #expect(names(draft) == expected)
    }

    @Test("Aralık dışı taşıma uygulanmaz")
    func moveOutOfRange() throws {
        var draft = try #require(RouteDraft(points: [here, gaziantep]))
        let applied9 = draft.move(fromOffsets: IndexSet(integer: 5), toOffset: 0)
        #expect(!applied9)
        let applied10 = draft.move(fromOffsets: IndexSet(integer: 0), toOffset: 3)
        #expect(!applied10)
        #expect(names(draft) == ["konum", "Gaziantep"])
    }

    @Test("Nokta adı, alt başlığı ve koordinatı türünden gelir")
    func pointPresentation() {
        let coordinate = GeoCoordinate(latitude: 37.18, longitude: 33.21)
        let place = RoutePoint(kind: .place(name: "Karaman", subtitle: "Türkiye", coordinate: coordinate))
        #expect(place.displayName == "Karaman")
        #expect(place.subtitle == "Türkiye")
        #expect(place.coordinate(currentLocation: nil) == coordinate)
        #expect(here.displayName == nil)
        #expect(here.coordinate(currentLocation: coordinate) == coordinate)
        #expect(here.coordinate(currentLocation: nil) == nil)
    }
}
