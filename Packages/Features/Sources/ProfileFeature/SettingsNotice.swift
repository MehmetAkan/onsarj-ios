import Foundation

/// Ayarlar listesinin üstünde kısa süre görünen bildirim (`StatusToast`). Her bildirimin kimliği yenidir; aynı
/// bildirim art arda da gösterilir.
struct SettingsNotice: Equatable, Identifiable {
    enum Kind: Equatable {
        /// "Araç" satırının hedefi okunamadı; bildirimde "Tekrar dene" vardır.
        case vehicleLoadFailed
        /// Ayarlar'dan açılan "Araç ekle" akışında araç eklendi.
        case vehicleAdded
        /// Destek kimliği panoya kopyalandı.
        case supportIDCopied
    }

    let id = UUID()
    let kind: Kind
}

/// Ayarlar'ın yığınında açılan araç sayfalarında araç listesinin değişmesi. Uygulama katmanı garajın yığınsız
/// girişinden gelen sinyali buna çevirir.
public enum SettingsVehicleChange: Sendable {
    case added
    case deleted
}
