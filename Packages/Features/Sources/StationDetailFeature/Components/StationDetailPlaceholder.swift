import Foundation
import OnsarjDomain

/// Yükleniyor halinde iskeleti çizen örnek detay. Gösterilmez: `.redacted(reason: .placeholder)` ile yalnızca
/// biçimi görünür; metinleri kullanıcıya ulaşmaz.
enum StationDetailPlaceholder {
    static func detail(for station: Station) -> StationDetail {
        let unit = StationUnit(
            availability: .unknown, connectors: [StationUnit.Connector(type: .ccs2, maxPowerKw: 150)])
        return StationDetail(
            station: station, address: String(repeating: "0", count: 32), city: nil, access: .public,
            operatorName: nil, greenEnergy: nil, maxPowerKw: 150, units: Array(repeating: unit, count: 4),
            rating: nil, myRating: nil, isFavorite: false, attribution: nil, lastVerifiedAt: nil)
    }
}
