import Testing

@testable import DesignSystem

@Suite("StatusToast")
struct StatusToastTests {
    @Test("Her bildirim türünün ses dosyası pakette")
    @MainActor
    func soundFilesExist() {
        #expect(StatusToastSound.url(for: .success) != nil)
        #expect(StatusToastSound.url(for: .error) != nil)
    }

    @Test("VoiceOver duyurusu başlık ve açıklamayı birlikte okur")
    func announcement() {
        #expect(StatusToast.success("Plan kaydedildi").announcement == "Plan kaydedildi")
        #expect(
            StatusToast.success("Plan kaydedildi", detail: "Kaydedilenler'de bulabilirsin.").announcement
                == "Plan kaydedildi. Kaydedilenler'de bulabilirsin."
        )
    }
}
