import Foundation
import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Araçta dayanıklılık: bağlantı kopunca navigasyon uyarısı, bağlantı gelince açılış listesinin yenilenmesi ve ilk
/// kilit açılışı öncesindeki metin.
@Suite("CarPlay: bağlantı ve kilit")
@MainActor
struct CarPlayResilienceTests {
    @Test("Navigasyonda bağlantı koparsa uyarı bir kez çıkar, bağlantı gelince ya da yolculuk bitince kalkar")
    func offlineNoticeDuringGuidance() {
        var state = CarPlayOfflineNoticeState()
        #expect(state.update(isOffline: false, isGuiding: true) == .none)
        #expect(state.update(isOffline: true, isGuiding: true) == .show)
        #expect(state.update(isOffline: true, isGuiding: true) == .none)
        #expect(state.update(isOffline: false, isGuiding: true) == .dismiss)
        #expect(state.update(isOffline: true, isGuiding: true) == .show)
        #expect(state.update(isOffline: true, isGuiding: false) == .dismiss)
    }

    @Test("Uyarı kapanınca aynı kopuşta yeniden çıkmaz; navigasyon yokken hiç çıkmaz")
    func offlineNoticeOncePerOutage() {
        var state = CarPlayOfflineNoticeState()
        #expect(state.update(isOffline: true, isGuiding: false) == .none)
        #expect(state.update(isOffline: true, isGuiding: true) == .show)
        state.noticeClosed()
        #expect(state.update(isOffline: true, isGuiding: true) == .none)
        #expect(state.update(isOffline: false, isGuiding: true) == .none)
        #expect(state.update(isOffline: true, isGuiding: true) == .show)
    }

    @Test("Bağlantı gelince eksik liste yenilenir; tam listeye ve başka adıma dokunulmaz")
    func listRefreshesWhenOnline() async {
        let lists = EntryLists([Self.incomplete, Self.complete])
        let model = CarPlayLaunchModel(sources: sources(lists))
        await model.open()
        #expect(model.phase == .list(Self.incomplete))
        await model.connectionRestored()
        #expect(model.phase == .list(Self.complete))
        await model.connectionRestored()
        #expect(lists.calls == 2)

        let closed = CarPlayLaunchModel(sources: sources(EntryLists([Self.incomplete])))
        await closed.connectionRestored()
        #expect(closed.phase == .closed)
    }

    @Test("İlk kilit açılışı öncesindeki metin boş değil ve telefona yönlendirmez")
    func lockedNotice() {
        let template = CarPlayLockedNotice.makeTemplate()
        #expect(template.emptyViewTitleVariants == [CarPlayLockedNotice.title])
        #expect(template.emptyViewSubtitleVariants == [CarPlayLockedNotice.message])
        #expect(!CarPlayLockedNotice.title.isEmpty && !CarPlayLockedNotice.message.isEmpty)
        #expect(template.sections.isEmpty)
    }

    private static let incomplete = CarPlayLaunchEntries(resume: nil, recent: [], saved: [], isIncomplete: true)
    private static let complete = CarPlayLaunchEntries(
        resume: CarPlayResumeEntry(destinationName: "Gaziantep"), recent: [], saved: [], isIncomplete: false)

    private func sources(_ lists: EntryLists) -> CarPlayLaunchSources {
        CarPlayLaunchSources(
            blocker: { nil }, entries: { lists.next() }, resume: {},
            planner: CarPlayRoutePlanner(
                vehicles: PlanTestVehicles(vehicles: []), batteryStore: LaunchBatteryStore(percent: nil, age: nil),
                preferences: SpyPreferencesStore(initial: .default), planning: LaunchPlanner(),
                currentLocation: { nil }, now: { .now }),
            start: { _ in false })
    }
}

/// Sırayla verilen listeler; son liste tekrar edilir.
@MainActor
private final class EntryLists {
    private let lists: [CarPlayLaunchEntries]
    private(set) var calls = 0

    init(_ lists: [CarPlayLaunchEntries]) {
        self.lists = lists
    }

    func next() -> CarPlayLaunchEntries {
        defer { calls += 1 }
        return lists[min(calls, lists.count - 1)]
    }
}
