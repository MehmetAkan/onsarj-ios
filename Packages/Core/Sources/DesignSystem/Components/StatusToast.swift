import CoreGraphics
import Foundation

/// Ekranın üstünde kısa süre görünen hap şeklindeki bildirim: hata/uyarı (kırmızı) ya da başarı (yeşil).
///
/// Uygulamadaki tüm gelip geçen hata ve başarı mesajları bununla gösterilir ("Değişiklik kaydedilemedi",
/// "Araç eklendi"). Karar isteyen onay soruları (silme, çıkış) sistem uyarısı olarak kalır; ekranın içeriği olan
/// "Yüklenemedi · Tekrar dene" durumları (`RetryMessage`) da bu bileşenle gösterilmez.
///
/// Değer yalnızca ne gösterileceğini taşır; görünümü `View.statusToast(_:placement:action:closeLabel:onDismiss:)`
/// çizer. Her bildirimin kimliği yenidir: aynı metin art arda gösterilse de süre baştan başlar ve metin yeniden
/// duyurulur.
public struct StatusToast: Identifiable, Equatable, Sendable {
    /// Bildirimin türü; rengi ve simgeyi belirler.
    public enum Kind: Sendable {
        /// Hata veya uyarı: kırmızı zemin, uyarı simgesi.
        case error
        /// Başarı: yeşil zemin, onay simgesi.
        case success
    }

    public let id: UUID
    public let kind: Kind
    public let message: String

    public init(_ kind: Kind, message: String, id: UUID = UUID()) {
        self.id = id
        self.kind = kind
        self.message = message
    }

    /// Hata veya uyarı bildirimi.
    public static func error(_ message: String) -> StatusToast {
        StatusToast(.error, message: message)
    }

    /// Başarı bildirimi.
    public static func success(_ message: String) -> StatusToast {
        StatusToast(.success, message: message)
    }

    /// Kendiliğinden kapanmadan önceki varsayılan süre (VoiceOver kapalıyken).
    public static let defaultDuration = Duration.seconds(3)

    /// Eylemi ("Geri al", "Tekrar dene") olan bildirimin süresi; kullanıcı eylemi bulup dokunabilsin diye
    /// varsayılandan uzundur.
    public static let actionDuration = Duration.seconds(6)
}

/// Bildirimin ekrandaki yeri: sayfanın üst çubuğundaki düğmelerin arasına, başlığın üstüne oturur.
///
/// Geri oku (veya soldaki yuvarlak düğme) ve X görünür ve dokunulabilir kalır; bildirim yalnızca başlığı örter.
/// Üst çubuğu olmayan sayfalarda (`top`) kenar boşluğundan kenar boşluğuna uzanır. Hap en az
/// `Spacing.minTapTarget` yüksekliğindedir; üst çubuğun düğme satırıyla aynı hizada durur.
public struct StatusToastPlacement: Equatable, Sendable {
    let leading: CGFloat
    let trailing: CGFloat
    let top: CGFloat

    /// - Parameters:
    ///   - leading: Sol kenardan uzaklık.
    ///   - trailing: Sağ kenardan uzaklık.
    ///   - top: Sayfanın (güvenli alanın) üst kenarından uzaklık.
    public init(leading: CGFloat, trailing: CGFloat, top: CGFloat) {
        self.leading = leading
        self.trailing = trailing
        self.top = top
    }

    /// Üst çubuğu olmayan sayfa (ör. ana harita): üstte, iki yanda kenar boşluğu.
    public static let top = StatusToastPlacement(
        leading: Spacing.screenMargin, trailing: Spacing.screenMargin, top: Spacing.sm)

    /// `ScreenHeader`'lı sayfa (açılış akışı): varsa geri okunun sağında.
    public static func screenHeader(backButton: Bool) -> StatusToastPlacement {
        StatusToastPlacement(leading: inset(backButton), trailing: Spacing.screenMargin, top: 0)
    }

    /// `ModalHeader`'lı sayfa: soldaki düğme (geri oku veya yuvarlak eylem) ile sağdaki düğmenin (X veya yuvarlak
    /// eylem) arasında.
    public static func modalHeader(leadingButton: Bool, trailingButton: Bool = true) -> StatusToastPlacement {
        StatusToastPlacement(leading: inset(leadingButton), trailing: inset(trailingButton), top: Spacing.lg)
    }

    /// Üstte yüzen düğmeleri (`FloatingMapButton`) olan sayfa (ör. istasyon detayı): düğmelerin arasında.
    public static func floatingButtons(leadingButton: Bool, trailingButton: Bool) -> StatusToastPlacement {
        StatusToastPlacement(leading: inset(leadingButton), trailing: inset(trailingButton), top: Spacing.sm)
    }

    /// Kenar boşluğu ve varsa düğmenin dokunma alanı ile aradaki boşluk.
    private static func inset(_ hasButton: Bool) -> CGFloat {
        Spacing.screenMargin + (hasButton ? Spacing.minTapTarget + Spacing.sm : 0)
    }
}
