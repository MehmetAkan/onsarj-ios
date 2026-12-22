import Foundation

/// Planın bir alternatifi: süre, enerji, rota çizgisi ve başlangıçtan hedefe sıralı duraklar.
///
/// Plan isteği en çok üç alternatif döner; ilki önerilen (seçili gelen) plandır. Karşılaştırma alanları
/// (`deltaMinutes`, `advantage`) önerilen plana göredir; önerilen planın kendisinde `nil`dir. Karşılaştırma
/// metni ("−14 dk · Enerji tasarrufu") backend'den gelmez, istemci yerelleştirerek üretir.
public struct RoutePlan: Sendable, Hashable, Identifiable {
    /// Planın tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    /// Planın etiketi; backend'in tanınmayan bir etiketi `nil` olur ve rozet gösterilmez.
    public let label: RoutePlanLabel?
    /// Kalkıştan varışa toplam süre (sürüş, şarj ve diğer beklemeler), dakika.
    public let totalDurationMinutes: Int
    public let drivingMinutes: Int
    public let chargingMinutes: Int
    public let distanceKm: Double
    /// Yolculukta harcanan toplam enerji, kWh.
    public let energyKwh: Double
    /// Rotanın çizgisi, başlangıçtan hedefe.
    public let geometry: [GeoCoordinate]
    /// Önerilen plana göre süre farkı, dakika (negatif: daha kısa). Önerilen planda `nil`.
    public let deltaMinutes: Int?
    /// Önerilen plana göre öne çıkan üstünlük; yoksa veya tanınmıyorsa `nil`.
    public let advantage: PlanAdvantage?
    /// Başlangıç ve hedef dahil sıralı duraklar.
    public let stops: [RoutePlanStop]
    /// Sonucun varsayımları ve sınırları, backend'in sırasıyla.
    public let warnings: [RoutePlanWarning]
    /// Planın aracı ve tercihleri (`Plan.request`); yanıtta yoksa ya da plan katalog aracıyla yapıldıysa `nil`.
    public let basis: RoutePlanBasis?

    public init(
        id: ID,
        label: RoutePlanLabel?,
        totalDurationMinutes: Int,
        drivingMinutes: Int,
        chargingMinutes: Int,
        distanceKm: Double,
        energyKwh: Double,
        geometry: [GeoCoordinate],
        deltaMinutes: Int?,
        advantage: PlanAdvantage?,
        stops: [RoutePlanStop],
        warnings: [RoutePlanWarning] = [],
        basis: RoutePlanBasis? = nil
    ) {
        self.id = id
        self.label = label
        self.totalDurationMinutes = totalDurationMinutes
        self.drivingMinutes = drivingMinutes
        self.chargingMinutes = chargingMinutes
        self.distanceKm = distanceKm
        self.energyKwh = energyKwh
        self.geometry = geometry
        self.deltaMinutes = deltaMinutes
        self.advantage = advantage
        self.stops = stops
        self.warnings = warnings
        self.basis = basis
    }

    /// Şarj duraklarının sayısı.
    public var chargeStopCount: Int {
        stops.filter(\.isCharge).count
    }

    /// Hedef durağı (son durak).
    public var destination: RoutePlanStop? {
        stops.last
    }

    /// Kalkış anı: başlangıç durağından ayrılış.
    public var departureTime: Date? {
        stops.first?.departureTime
    }
}

/// Planın etiketi; özet kartındaki rozet.
public enum RoutePlanLabel: Sendable, Hashable, CaseIterable {
    case recommended
    case fastest
    case fewestStops
}

/// Bir alternatifin önerilen plana göre öne çıkan üstünlüğü; haritadaki karşılaştırma balonunda gösterilir.
public enum PlanAdvantage: Sendable, Hashable, CaseIterable {
    case energySaving
    case fewerStops
    case faster
}
