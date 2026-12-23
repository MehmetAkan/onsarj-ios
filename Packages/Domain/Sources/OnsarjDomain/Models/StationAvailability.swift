/// Bir istasyonun ya da ünitenin anlık müsaitliği; haritada pinin altındaki noktanın rengi.
///
/// İstasyon uçları yalnızca `available`, `unavailable` ve `unknown` üretir (backend'in `status` değeri tek
/// ünite ya da istasyon içindir). `partial` yalnızca plan fixture'ının durak verisinde geçer; plan backend'e
/// bağlanınca (API-6) kalkar, sözleşmedeki şarj durağında müsaitlik alanı yoktur.
public enum StationAvailability: String, Sendable, Hashable, CaseIterable {
    /// Boş.
    case available
    /// En az bir soket dolu, en az biri boş (yalnızca plan fixture'ı).
    case partial
    /// Dolu, rezerve veya arızalı.
    case unavailable
    /// Canlı veri yok.
    case unknown
}

extension StationAvailability {
    /// Boş ve toplam soket sayısından müsaitlik; plan duraklarının kuralı. `available` `nil` ise canlı veri yoktur.
    public init(available: Int?, total: Int) {
        guard let available, total > 0 else {
            self = .unknown
            return
        }
        switch available {
        case total...: self = .available
        case 1...: self = .partial
        default: self = .unavailable
        }
    }

    /// Boş ünite sayısından müsaitlik; istasyon detayının kuralı: en az bir boş ünite → müsait, hiç yok → müsait
    /// değil, canlı veri yok (`nil`) → bilinmiyor. "Kısmen" durumu yoktur.
    public init(availableUnits: Int?) {
        switch availableUnits {
        case nil: self = .unknown
        case let count? where count > 0: self = .available
        default: self = .unavailable
        }
    }
}
