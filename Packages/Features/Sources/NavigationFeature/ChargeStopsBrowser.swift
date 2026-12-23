import Foundation
import Observation
import OnsarjDomain

/// Navigasyonda "Şarj" şeridinin durumu: kalan şarj durakları, seçili durak ve dokunulmayınca kapanma. Şerit yalnızca
/// bakmak içindir, planı değiştirmez. Her seçim ve haritaya dokunuş `idleDelay` süresini baştan başlatır; süre
/// dolunca `onIdle` çağrılır (ekran şeridi kapatır, kamera sürücüyü izlemeye döner).
@MainActor
@Observable
final class ChargeStopsBrowser {
    /// Son dokunuştan sonra şeridin açık kaldığı süre.
    static let idleDelay: Duration = .seconds(8)

    private(set) var items: [ChargeStopItem] = []
    private(set) var selectedID: RoutePlanStop.ID?
    private(set) var isOpen = false

    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void
    @ObservationIgnored private var idling: Task<Void, Never>?
    @ObservationIgnored private var onIdle: (() -> Void)?

    /// - Parameter sleep: Bekleme; testler anında dönen bir bekleme verir.
    init(sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.sleep = sleep
    }

    /// Seçili durak; şerit kapalıysa ya da durak yoksa `nil`.
    var selected: ChargeStopItem? {
        items.first { $0.id == selectedID }
    }

    /// Şeridi açar; ilk durak seçilidir.
    func open(_ items: [ChargeStopItem], onIdle: @escaping () -> Void) {
        self.items = items
        selectedID = items.first?.id
        isOpen = true
        self.onIdle = onIdle
        restartIdle()
    }

    /// Durağı seçer; seçim değiştiyse durağı döner.
    @discardableResult
    func select(_ id: RoutePlanStop.ID) -> ChargeStopItem? {
        guard isOpen else { return nil }
        restartIdle()
        guard id != selectedID, let item = items.first(where: { $0.id == id }) else { return nil }
        selectedID = id
        return item
    }

    /// Sürücü haritaya dokundu: şerit açık kalır.
    func keepAlive() {
        if isOpen { restartIdle() }
    }

    func close() {
        idling?.cancel()
        idling = nil
        onIdle = nil
        isOpen = false
        items = []
        selectedID = nil
    }

    /// Bekleyen kapanmanın bitmesini bekler (testler için).
    func waitForIdle() async {
        await idling?.value
    }

    private func restartIdle() {
        idling?.cancel()
        idling = Task { [weak self, sleep] in
            do {
                try await sleep(Self.idleDelay)
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            self.onIdle?()
        }
    }
}
