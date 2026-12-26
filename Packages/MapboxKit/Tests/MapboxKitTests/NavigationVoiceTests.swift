import AVFAudio
import Testing

@testable import NavigationEngine

/// Sesli yönlendirmenin konuşup konuşmayacağı: sürücünün tercihi ve sistemin sesli komut biçimi (Apple'ın CarPlay
/// navigasyon kuralı).
@Suite("Navigasyon sesi")
struct NavigationVoiceTests {
    @Test("Sistem sesli komut istemezse (ör. telefon görüşmesi) yönlendirme susar")
    func promptStyleNone() {
        #expect(!NavigationSession.speaks(isMuted: false, promptStyle: .none))
    }

    @Test("Kısa ve normal biçimde konuşur; sürücü kapattıysa susar")
    func otherStyles() {
        #expect(NavigationSession.speaks(isMuted: false, promptStyle: .short))
        #expect(NavigationSession.speaks(isMuted: false, promptStyle: .normal))
        #expect(!NavigationSession.speaks(isMuted: true, promptStyle: .normal))
    }
}
