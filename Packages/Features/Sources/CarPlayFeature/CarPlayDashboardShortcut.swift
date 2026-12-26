import DesignSystem

/// Gösterge panelinin kısayol düğmesi (navigasyon yokken; en çok iki). Ev ve İş kayıtlıysa onlar, yer kalırsa açılış
/// listesini açan "Planlar". Plan başlatılamıyorsa (misafir, konum izni yok) düğme gösterilmez; panelde yalnızca harita
/// durur. Navigasyon sürerken düğmeleri Apple gizler, panelde sıradaki dönüş görünür.
public enum CarPlayDashboardShortcut: Equatable, Sendable {
    /// Ev ya da İş: konumdan o yere plan istenir.
    case place(CarPlayPlanEntry)
    /// Açılış listesi.
    case plans

    /// Panelin gösterebildiği en çok düğme (`CPDashboardController.shortcutButtons`).
    static let limit = 2

    /// - Parameters:
    ///   - entries: Açılış listesinin içeriği; alınamadıysa `nil` (yalnızca "Planlar").
    ///   - isBlocked: Plan başlatılamıyor.
    static func make(entries: CarPlayLaunchEntries?, isBlocked: Bool) -> [Self] {
        guard !isBlocked else { return [] }
        let places = (entries?.shortcuts ?? []).map(Self.place)
        return Array((places + [.plans]).prefix(limit))
    }

    var title: String {
        switch self {
        case .place(let entry): entry.title
        case .plans: CarPlayLaunchText.title
        }
    }

    /// Ev ve İş'te adres; yoksa alt metin yazılmaz.
    var subtitle: String? {
        switch self {
        case .place(let entry): entry.detail
        case .plans: nil
        }
    }

    var icon: AppIcon {
        switch self {
        case .place(let entry): entry.shortcut == .work ? .work : .home
        case .plans: .saved
        }
    }
}
