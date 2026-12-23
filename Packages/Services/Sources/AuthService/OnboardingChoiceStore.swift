import Foundation

/// Karşılama seçiminin cihazdaki kaydı (K-30): kullanıcı misafir olarak devam etti ya da kayıt oldu. Kayıt varken
/// açılış karşılama ekranını atlar. Çıkış ve hesap silmede sıfırlanır. Gizli bilgi değildir, `UserDefaults`'ta durur.
public final class OnboardingChoiceStore: Sendable {
    private static let key = "onsarj.onboarding.completed"

    private let suiteName: String?

    /// - Parameter suiteName: `UserDefaults` takımı; `nil` standart. Testler ve fixture kipi ayrı takım verir.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    /// Seçim yapıldı mı.
    public var isCompleted: Bool {
        defaults()?.bool(forKey: Self.key) ?? false
    }

    /// Misafir seçimi veya başarılı kayıt.
    public func markCompleted() {
        defaults()?.set(true, forKey: Self.key)
    }

    /// Çıkış veya hesap silme: bir sonraki açılış karşılama ekranıyla başlar.
    public func reset() {
        defaults()?.removeObject(forKey: Self.key)
    }

    private func defaults() -> UserDefaults? {
        suiteName.map { UserDefaults(suiteName: $0) } ?? .standard
    }
}
