import Foundation
import Security

/// Telefon yeniden başladıktan sonra kilidi en az bir kez açıldı mı?
///
/// Uygulamanın verisi (Keychain `AfterFirstUnlock`, dosyalar ve `UserDefaults` için iOS'un varsayılanı
/// `completeUntilFirstUserAuthentication`) ilk kilit açılışından sonra ekran kilitliyken de okunur. Bu yüzden
/// `UIApplication.isProtectedDataAvailable` doğru ölçü değildir: o, `complete` koruma sınıfını izler ve parolalı
/// telefonda **her** kilitlenmede birkaç saniye sonra `false` olur. Burada aynı sınıftaki bir Keychain kaydı denenir:
/// ilk kilit açılışından önce Keychain `errSecInteractionNotAllowed` döner, sonra okunur ya da yazılır.
public enum FirstUnlockState {
    private static let store = KeychainStore(service: "com.onsarj.first-unlock")
    private static let account = "probe"

    /// İlk kilit açılışı olduysa `true`. Beklenmeyen bir Keychain hatasında da `true` döner: araç ekranı sonsuza dek
    /// beklemesin, okuma hatasını asıl kayıtları okuyan servis ele alır.
    public static func hasOccurred() -> Bool {
        do {
            if try store.data(for: account) != nil { return true }
            try store.set(Data([1]), for: account)
            return true
        } catch {
            return hasOccurred(afterKeychainStatus: error.status)
        }
    }

    /// Keychain hata koduna göre karar; yalnızca "kilit hiç açılmadı" kodu `false` verir.
    static func hasOccurred(afterKeychainStatus status: OSStatus) -> Bool {
        status != errSecInteractionNotAllowed
    }
}
