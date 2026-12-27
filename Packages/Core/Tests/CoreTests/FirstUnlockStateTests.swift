import Security
import Testing

@testable import Storage

/// İlk kilit açılışının Keychain'le ayırt edilmesi.
@Suite("FirstUnlockState")
struct FirstUnlockStateTests {
    @Test("Kilit hiç açılmadıysa (errSecInteractionNotAllowed) false, başka hatada true")
    func keychainStatusDecision() {
        #expect(FirstUnlockState.hasOccurred(afterKeychainStatus: errSecInteractionNotAllowed) == false)
        #expect(FirstUnlockState.hasOccurred(afterKeychainStatus: errSecItemNotFound))
        #expect(FirstUnlockState.hasOccurred(afterKeychainStatus: errSecDecode))
    }

    @Test("Kilidi açık cihazda (test ortamı) true; iki kez sorulunca da")
    func unlockedDevice() {
        #expect(FirstUnlockState.hasOccurred())
        #expect(FirstUnlockState.hasOccurred())
    }
}
