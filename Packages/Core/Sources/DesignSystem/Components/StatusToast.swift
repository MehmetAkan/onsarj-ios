import CoreGraphics
import Foundation

/// Ekranın üstünde kısa süre görünen bildirim kartı: hata (kırmızı halkalı simge), uyarı (turuncu üçgen) ya da başarı
/// (yeşil halkalı onay). Başlık tek satırlık mesajdır; isteğe bağlı açıklama altında daha soluk yazılır.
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
        /// Hata: kırmızı halkalı simge, olumsuz ses ve hata titreşimi.
        case error
        /// Uyarı: işlem oldu ama dikkat edilecek bir durum var (ör. planda yavaş şarj cihazı). Turuncu üçgen simge;
        /// ses çalmaz, yalnızca hafif titreşim verir (hatayla karışmasın diye).
        case warning
        /// Başarı: yeşil halkalı onay simgesi.
        case success
    }

    public let id: UUID
    public let kind: Kind
    /// Başlık: ne oldu ("Plan kaydedildi").
    public let message: String
    /// Başlığın altındaki isteğe bağlı açıklama: sonuç nerede, ne yapılabilir ("Kaydedilenler'de bulabilirsin").
    public let detail: String?

    public init(_ kind: Kind, message: String, detail: String? = nil, id: UUID = UUID()) {
        self.id = id
        self.kind = kind
        self.message = message
        self.detail = detail
    }

    /// Hata bildirimi.
    public static func error(_ message: String, detail: String? = nil) -> StatusToast {
        StatusToast(.error, message: message, detail: detail)
    }

    /// Uyarı bildirimi.
    public static func warning(_ message: String, detail: String? = nil) -> StatusToast {
        StatusToast(.warning, message: message, detail: detail)
    }

    /// Başarı bildirimi.
    public static func success(_ message: String, detail: String? = nil) -> StatusToast {
        StatusToast(.success, message: message, detail: detail)
    }

    /// VoiceOver'ın duyurduğu metin: başlık ve varsa açıklama.
    var announcement: String {
        [message, detail].compactMap(\.self).joined(separator: ". ")
    }

    /// Kendiliğinden kapanmadan önceki varsayılan süre (VoiceOver kapalıyken).
    public static let defaultDuration = Duration.seconds(3)

    /// Eylemi ("Geri al", "Tekrar dene") olan bildirimin süresi; kullanıcı eylemi bulup dokunabilsin diye
    /// varsayılandan uzundur.
    public static let actionDuration = Duration.seconds(6)
}

/// Bildirimin önizlemelerdeki yeri (uygulamada bildirim her zaman `StatusToastHost` ile ekranın en üstünde, kenar
/// boşluğundan kenar boşluğuna çizilir; bkz. `View.statusToast`): sayfanın üst çubuğundaki düğmelerin arasına,
/// başlığın üstüne oturur. Üst çubuğu olmayan sayfalarda (`top`) kenar boşluğundan kenar boşluğuna uzanır.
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
