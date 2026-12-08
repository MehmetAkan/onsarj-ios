import SwiftUI

/// Konum izninin Ayarlar'da gösterilen hali.
///
/// Uygulama katmanı konum modülündeki izin durumunu buna çevirir; Ayarlar konum modülünü tanımaz. Uygulama yalnızca
/// "Uygulamayı kullanırken" iznini ister (CLAUDE.md 7), bu yüzden izin verilmiş hal tek bir durumdur.
public enum LocationAccess: Sendable, Equatable {
    /// Henüz sorulmadı.
    case notDetermined
    /// Kapalı veya kısıtlı.
    case denied
    /// İzin verildi.
    case whileUsing

    var titleKey: LocalizedStringKey {
        switch self {
        case .notDetermined: "privacy.location.notDetermined"
        case .denied: "privacy.location.denied"
        case .whileUsing: "privacy.location.whileUsing"
        }
    }
}
