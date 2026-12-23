import Foundation
import Observation

/// Navigasyon haritasındaki düğmelerin ("+", "−", konuma dönüş) görünürlüğü: haritaya dokununca görünür,
/// `hideDelay` boyunca dokunulmazsa kaybolur. Her yeni dokunuş ve düğmeye basış süreyi baştan başlatır.
///
/// Ekran ayrıca iki durumda düğmeleri bundan bağımsız gösterir: kamera takipte değilse konuma dönüş düğmesi, VoiceOver
/// açıksa tüm düğmeler (`NavigationScreen`).
@MainActor
@Observable
final class MapControlsVisibility {
    /// Son dokunuştan sonra düğmelerin ekranda kaldığı süre.
    static let hideDelay: Duration = .seconds(5)

    private(set) var isRevealed = false

    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void
    @ObservationIgnored private var hiding: Task<Void, Never>?

    /// - Parameter sleep: Bekleme; testler anında dönen bir bekleme verir.
    init(sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.sleep = sleep
    }

    /// Düğmeleri gösterir ve kaybolma süresini baştan başlatır.
    func reveal() {
        isRevealed = true
        hiding?.cancel()
        hiding = Task { [weak self, sleep] in
            do {
                try await sleep(Self.hideDelay)
            } catch {
                return
            }
            self?.isRevealed = false
        }
    }

    /// Bekleyen kaybolmanın bitmesini bekler (testler için).
    func waitForHiding() async {
        await hiding?.value
    }
}
