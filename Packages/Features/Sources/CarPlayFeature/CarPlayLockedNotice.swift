import CarPlay
import Localization

/// Telefon yeniden başladıktan sonra kilidi henüz hiç açılmadı: oturum ve ayarlar okunamaz (Keychain kayıtları ilk
/// kilit açılışından sonra erişilebilir). Araç ekranında haritanın yerine bu durumu söyleyen boş bir liste durur;
/// kilit açılınca uygulama katmanı asıl arayüzü kurar. Metin sürücüyü telefonu kullanmaya yönlendirmez, yalnızca
/// durumu söyler (Apple kuralı).
public enum CarPlayLockedNotice {
    public static var title: String { String(localized: "carplay.locked.title", bundle: .onsarj) }
    public static var message: String { String(localized: "carplay.locked.message", bundle: .onsarj) }

    /// Kök şablon: başlıksız, satırsız liste; boş liste metni durumu söyler.
    public static func makeTemplate() -> CPListTemplate {
        let template = CPListTemplate(title: nil, sections: [])
        template.emptyViewTitleVariants = [title]
        template.emptyViewSubtitleVariants = [message]
        return template
    }
}
