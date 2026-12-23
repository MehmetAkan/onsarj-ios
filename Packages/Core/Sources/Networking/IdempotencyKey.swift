import Foundation

/// Yinelenmesi zararlı yazma isteklerinin (ör. `POST /plans`) `Idempotency-Key` başlığı. Aynı işlem yeniden
/// denenirken **aynı** anahtar gönderilir; sunucu ikinci isteği yeni iş saymaz. Her yeni işlem için yeni anahtar
/// üretilir.
public struct IdempotencyKey: Sendable, Hashable {
    /// Başlığın adı.
    public static let headerName = "Idempotency-Key"

    public let rawValue: String

    /// Yeni, rastgele anahtar (UUID, küçük harf).
    public init() {
        rawValue = UUID().uuidString.lowercased()
    }

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}
