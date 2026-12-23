import OnsarjCore
import OnsarjDomain

/// Yolculuk eylemlerinin sırası. Eylemler yerel durumda hemen uygulanır (ekran beklemez), sunucuya sırayla gider.
///
/// - Bağlantı yoksa sıra bekler; bir sonraki `send`'de ya da konum turunda (`resend`) yeniden denenir (navigasyon
///   durmaz, CLAUDE.md 5.5). Sıra her değişince cihaza yazılır; uygulama kapanıp açılınca `restore` ile geri gelir.
/// - `versionConflict`: güncel yolculuk alınır; eylem hâlâ geçerliyse bir kez daha denenir, değilse atlanır.
/// - Geçersiz geçiş ve diğer hatalar: eylem atlanır, günlüğe yazılır.
@MainActor
final class JourneySync {
    /// Sunucunun son bildirdiği yolculuk.
    private(set) var journey: Journey
    private let repository: any JourneyRepository
    private var pending: [JourneyAction] = []
    private var isFlushing = false
    private let log = Log(.journeys)

    init(journey: Journey, repository: any JourneyRepository) {
        self.journey = journey
        self.repository = repository
    }

    /// Bekleyen eylemler uygulanmış haliyle yerel durum.
    var localState: JourneyState {
        pending.reduce(journey.state) { $0.applying($1) ?? $0 }
    }

    /// Cihazda saklanan bekleyen eylemleri sıranın başına alır ve göndermeyi dener (navigasyon açılırken).
    func restore() async {
        let kept = await repository.pendingActions(for: journey.id)
        guard !kept.isEmpty else { return }
        pending = kept + pending
        await flush()
    }

    /// Eylem yerel duruma göre geçerliyse sıraya ekler; sonra sırayı gönderir.
    /// - Parameter isValid: Eylemin hangi durumda anlamlı olduğu (ör. yalnızca `created` iken `start`).
    func send(_ action: JourneyAction, when isValid: (JourneyState) -> Bool) async {
        let state = localState
        if isValid(state), state.applying(action) != nil {
            pending.append(action)
            await keep()
        }
        await flush()
    }

    /// Başka bir işlemle değişen yolculuğu (ör. yeni planın uygulanması) son bilinen hal yapar.
    func adopt(_ journey: Journey) {
        guard journey.version >= self.journey.version else { return }
        self.journey = journey
    }

    /// Bekleyen eylemleri yeniden dener (ör. bağlantı geri geldiğinde); sıra boşsa bir şey yapmaz.
    func resend() async {
        await flush()
    }

    private func flush() async {
        guard !isFlushing else { return }
        isFlushing = true
        defer { isFlushing = false }
        while let action = pending.first {
            guard await deliver(action) else { return }
            pending.removeFirst()
            await keep()
        }
    }

    /// Sıranın cihazdaki kopyası.
    private func keep() async {
        await repository.keepPendingActions(pending, for: journey.id)
    }

    /// - Returns: Eylem sıradan çıkarılmalı mı (gönderildi ya da atlandı); bağlantı yoksa `false`.
    private func deliver(_ action: JourneyAction, retrying: Bool = false) async -> Bool {
        do {
            journey = try await repository.perform(action, on: journey.id, expectedVersion: journey.version)
            return true
        } catch JourneyError.offline {
            return false
        } catch JourneyError.versionConflict where !retrying {
            guard let current = try? await repository.journey(journey.id) else { return false }
            journey = current
            guard current.state.applying(action) != nil else { return true }
            return await deliver(action, retrying: true)
        } catch {
            log.notice("Yolculuk eylemi atlandı: \(action.kind) (\(error))")
            return true
        }
    }
}
