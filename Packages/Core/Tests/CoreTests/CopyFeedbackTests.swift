import Testing

@testable import DesignSystem

@Suite("Kopyala düğmesi: geri bildirim")
@MainActor
struct CopyFeedbackTests {
    @Test("Kopyalama metni yazdırır, geri bildirimi gösterir ve titreşim sayacını artırır")
    func copyShowsFeedback() {
        var pasteboard: [String] = []
        let feedback = CopyFeedback()
        #expect(!feedback.isShowing)

        feedback.copy { pasteboard.append("2571. Sokak 4/2, Kepez") }
        #expect(pasteboard == ["2571. Sokak 4/2, Kepez"])
        #expect(feedback.isShowing)
        #expect(feedback.count == 1)

        feedback.copy { pasteboard.append("3052735") }
        #expect(pasteboard.count == 2)
        #expect(feedback.count == 2)
    }

    @Test("Geri bildirim süre dolunca kaybolur")
    func feedbackHidesAfterDuration() async throws {
        let feedback = CopyFeedback(duration: .milliseconds(50))
        feedback.copy {}
        #expect(feedback.isShowing)
        try await Task.sleep(for: .milliseconds(300))
        #expect(!feedback.isShowing)
    }

    @Test("Varsayılan süre iki saniyedir")
    func defaultDuration() {
        #expect(CopyFeedback.defaultDuration == .seconds(2))
    }
}
