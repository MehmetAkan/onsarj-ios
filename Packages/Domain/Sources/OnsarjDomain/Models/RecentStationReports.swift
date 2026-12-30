import Foundation

/// Son 7 gündeki sorun bildirimlerinin özeti (backend `RecentReports`). Bildirimler incelenmeden yayımlandığı için
/// backend en az iki farklı kullanıcı bildirmedikçe özet vermez.
public struct RecentStationReports: Sendable, Hashable {
    /// Son bildirimin saati (saat başına yuvarlı; dakika gösterilmez).
    public let lastReportedAt: Date
    /// En az iki farklı kullanıcının bildirdiği türler; çok bildirilen önce.
    public let kinds: [StationReportKind]
    /// Son 7 günde bu türleri bildiren farklı kullanıcı sayısı.
    public let reporterCount: Int
    /// Bütün bildirimler çözüldüyse son çözümün saati; çözülmemiş bildirim varsa `nil`.
    public let resolvedAt: Date?

    public init(lastReportedAt: Date, kinds: [StationReportKind], reporterCount: Int, resolvedAt: Date?) {
        self.lastReportedAt = lastReportedAt
        self.kinds = kinds
        self.reporterCount = reporterCount
        self.resolvedAt = resolvedAt
    }

    /// Çözülmemiş bildirim var mı.
    public var isOpen: Bool { resolvedAt == nil }
}
