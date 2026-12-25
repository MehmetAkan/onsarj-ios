/// Arama geçmişinin cihazdaki deposu. En yeni kayıt başta; aynı hedef bir kez bulunur.
public protocol SearchHistoryStoring: Sendable {
    /// Kayıtlar, en yenisi başta.
    func entries() async -> [SearchHistoryEntry]

    /// Kaydı başa ekler; aynı hedef varsa öne taşınır. Sınırı aşan en eski kayıt düşer.
    func record(_ entry: SearchHistoryEntry) async

    /// Hedefin kaydını siler; yoksa bir şey yapmaz.
    func remove(_ target: SearchHistoryEntry.Target) async

    /// Tüm geçmişi siler (çıkış, hesap silme).
    func removeAll() async
}
