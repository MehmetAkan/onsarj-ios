import OnsarjDomain
import Testing

@Suite("Durak kısıtları ve kalıthirdı kaçınılan istasyonlar")
struct RoutePlanConstraintsTests {
    private let first = Station.ID("first")
    private let second = Station.ID("second")
    private let third = Station.ID("third")

    @Test("Değiştirme zinciri tek kayda iner; ilk istasyona dönmek kaydı siler")
    func replacementChain() {
        var constraints = RoutePlanConstraints.none
        constraints.replace(first, with: second)
        constraints.replace(second, with: third)
        #expect(constraints.replacedStops == [StopReplacement(originalStationID: first, replacementStationID: third)])
        constraints.replace(third, with: first)
        #expect(constraints.replacedStops.isEmpty)
    }

    @Test("Seçilen istasyon kaçınılanlardan çıkar; kaçınılan istasyonun değiştirme ve sabitleme kaydı kalkar")
    func avoidAndReplace() {
        var constraints = RoutePlanConstraints(avoidedStationIDs: [second])
        constraints.replace(first, with: second)
        #expect(!constraints.avoidedStationIDs.contains(second))
        constraints.pinnedStationIDs.insert(second)
        constraints.avoid(second)
        #expect(constraints.avoidedStationIDs == [second])
        #expect(constraints.replacedStops.isEmpty && constraints.pinnedStationIDs.isEmpty)
    }

    @Test("Kalıthirdı kaçınılan istasyonlar tekrarsız ve ekleme sırasıyla tutulur")
    func permanentAvoidance() {
        var preferences = RoutePreferences(avoidedStationIDs: [first, second, first])
        #expect(preferences.avoidedStationIDs == [first, second])
        preferences.avoidStation(first)
        preferences.avoidStation(third)
        #expect(preferences.avoidedStationIDs == [first, second, third])
        preferences.removeAvoidedStation(second)
        #expect(preferences.avoidedStationIDs == [first, third])
    }
}
