import Testing

@testable import NavigationFeature

/// Navigasyon haritasındaki düğmelerin dokununca görünüp süre dolunca kaybolması.
@Suite("Harita düğmelerinin görünürlüğü")
@MainActor
struct MapControlsVisibilityTests {
    @Test("Başta gizli; dokununca görünür, süre dolunca kaybolur")
    func revealsAndHides() async {
        let visibility = MapControlsVisibility(sleep: { _ in })
        #expect(!visibility.isRevealed)
        visibility.reveal()
        #expect(visibility.isRevealed)
        await visibility.waitForHiding()
        #expect(!visibility.isRevealed)
    }

    @Test("Yeni dokunuş süreyi baştan başlatır; önceki bekleme düğmeleri gizlemez")
    func newTouchRestartsTimer() async {
        let gate = Gate()
        let visibility = MapControlsVisibility(sleep: { _ in try await gate.wait() })
        visibility.reveal()
        visibility.reveal()
        #expect(visibility.isRevealed)
        await gate.open()
        await visibility.waitForHiding()
        #expect(!visibility.isRevealed)
    }

    /// Açılana kadar bekleten kapı; iptal edilen bekleme hata fırlatır.
    actor Gate {
        private var waiters: [CheckedContinuation<Void, Never>] = []
        private var isOpen = false

        func wait() async throws {
            if !isOpen {
                await withCheckedContinuation { waiters.append($0) }
            }
            try Task.checkCancellation()
        }

        func open() {
            isOpen = true
            waiters.forEach { $0.resume() }
            waiters = []
        }
    }
}
