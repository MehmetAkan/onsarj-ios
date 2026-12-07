import OnsarjDomain

/// Hedefler ekranının aramadan istediği nokta: yeni bir durak veya bir noktanın yerine geçecek yer.
///
/// Ekran aramayı kendisi açmaz (CLAUDE.md 5.3 kural 1); hedefi dışarı bildirir. Uygulama katmanı aramayı seçim
/// kipinde açar, seçilen satırı `RoutePoint`'e çözer ve `apply(_:to:)` ile taslağa yazar.
public enum RoutePickTarget: Sendable, Hashable, Identifiable {
    /// "Durak ekle": seçilen yer hedeften önceye eklenir.
    case insertStop
    /// Satıra dokunuldu: seçilen yer o noktanın yerine geçer.
    case replace(RoutePoint.ID)

    /// Seçimin amacı; arama sayfasının başlığı buna göre seçilir.
    public enum Purpose: Sendable, Hashable {
        case addStop
        case start
        case stop
        case destination
    }

    public var id: String {
        switch self {
        case .insertStop: "insertStop"
        case .replace(let pointID): "replace-\(pointID.rawValue.uuidString)"
        }
    }

    /// Hedefin taslaktaki amacı: değiştirilen noktanın sırasına göre başlangıç, durak veya hedef.
    public func purpose(in draft: RouteDraft) -> Purpose {
        guard case .replace(let pointID) = self, let index = draft.index(of: pointID) else { return .addStop }
        switch index {
        case 0: return .start
        case draft.points.count - 1: return .destination
        default: return .stop
        }
    }

    /// "Benim konumum" seçilebilir mi: taslakta konum yoksa ya da değiştirilen nokta konumun kendisiyse.
    public func offersCurrentLocation(in draft: RouteDraft) -> Bool {
        guard draft.containsCurrentLocation else { return true }
        guard case .replace(let pointID) = self, let index = draft.index(of: pointID) else { return false }
        return draft.points[index].isCurrentLocation
    }

    /// Seçilen noktayı taslağa yazar. Değişmezi bozacaksa (ör. ikinci konum) taslak değişmez ve `false` döner.
    @discardableResult
    public func apply(_ point: RoutePoint, to draft: inout RouteDraft) -> Bool {
        switch self {
        case .insertStop: draft.insertStop(point)
        case .replace(let pointID): draft.replace(pointID, with: point)
        }
    }
}
