import Foundation
import OnsarjDomain

/// Açılıştaki ilk ekran (K-30).
public enum LaunchDestination: Sendable, Equatable {
    /// Karşılama; atlanamaz. Misafir olarak devam etmenin tek yolu telefon ekranındaki düğmedir.
    case welcome
    /// Kayıtlı ama adsız oturum: ad girilmeden haritaya geçilmez.
    case nameEntry
    /// Ana harita.
    case home

    /// - Parameters:
    ///   - restored: Keychain'deki oturum (ağ beklenmez).
    ///   - onboardingCompleted: Misafir seçimi yapıldı ya da kayıt olundu; çıkışta sıfırlanır.
    ///   - now: Saat; yenileme süresi geçmiş kayıtlı oturum açılışta biter, kullanıcı misafir olarak devam eder.
    public init(restored: StoredSession?, onboardingCompleted: Bool, now: Date) {
        if let restored, restored.kind == .registered, restored.tokens.refreshExpiresAt > now {
            self = restored.needsName ? .nameEntry : .home
        } else {
            self = onboardingCompleted ? .home : .welcome
        }
    }
}
