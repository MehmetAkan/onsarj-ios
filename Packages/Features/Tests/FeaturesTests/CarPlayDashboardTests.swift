import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Gösterge paneli: navigasyon yokken kısayol düğmeleri ve basılan düğmenin araç ekranına taşınması.
@Suite("CarPlay: gösterge paneli")
@MainActor
struct CarPlayDashboardTests {
    @Test("Ev ve İş kayıtlıysa iki düğme onlar; biri kayıtlıysa yanında Planlar; hiçbiri yoksa yalnızca Planlar")
    func shortcutsFromPlaces() {
        let home = Self.entry("shortcut-home", .home)
        let work = Self.entry("shortcut-work", .work)
        #expect(Self.shortcuts([home, work]) == [.place(home), .place(work)])
        #expect(Self.shortcuts([work]) == [.place(work), .plans])
        #expect(Self.shortcuts([]) == [.plans])
        #expect(CarPlayDashboardShortcut.make(entries: nil, isBlocked: false) == [.plans])
        #expect(CarPlayDashboardShortcut.place(work).icon == .work)
        #expect(CarPlayDashboardShortcut.place(home).icon == .home)
        #expect(CarPlayDashboardShortcut.place(home).subtitle == "Adres")
        #expect(CarPlayDashboardShortcut.plans.subtitle == nil)
    }

    @Test("Plan başlatılamıyorsa (misafir, konum izni yok) düğme gösterilmez")
    func blockedHasNoShortcuts() {
        let home = Self.entry("shortcut-home", .home)
        #expect(CarPlayDashboardShortcut.make(entries: Self.entries([home]), isBlocked: true).isEmpty)
    }

    @Test("Araç ekranı bağlı değilken basılan düğme bekler, bağlanınca bir kez uygulanır; son basılan geçerlidir")
    func relayKeepsPendingRequest() {
        let relay = CarPlayShortcutRelay()
        var received: [CarPlayDashboardShortcut] = []
        relay.request(.plans)
        relay.request(.place(Self.entry("shortcut-home", .home)))
        relay.onRequest = { received.append($0) }
        #expect(received == [.place(Self.entry("shortcut-home", .home))])
        relay.request(.plans)
        #expect(received.count == 2)
        relay.onRequest = nil
        relay.request(.plans)
        #expect(received.count == 2)
    }

    private static func entry(_ id: String, _ shortcut: CarPlayShortcutPlace) -> CarPlayPlanEntry {
        CarPlayPlanEntry(id: id, title: id, detail: "Adres", draft: draft, savedPlanID: nil, shortcut: shortcut)
    }

    private static func shortcuts(_ places: [CarPlayPlanEntry]) -> [CarPlayDashboardShortcut] {
        CarPlayDashboardShortcut.make(entries: entries(places), isBlocked: false)
    }

    private static func entries(_ shortcuts: [CarPlayPlanEntry]) -> CarPlayLaunchEntries {
        CarPlayLaunchEntries(resume: nil, shortcuts: shortcuts, recent: [], saved: [], isIncomplete: false)
    }

    private static let draft: RouteDraft = {
        let konya = RoutePoint(
            kind: .place(name: "Konya", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.87, longitude: 32.48)))
        guard let draft = RouteDraft(fromCurrentLocationTo: konya) else { fatalError("Konya geçerli bir hedef") }
        return draft
    }()
}
