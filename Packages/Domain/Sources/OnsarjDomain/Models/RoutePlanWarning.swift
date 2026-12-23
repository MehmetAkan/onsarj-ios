/// Plan sonucunun varsayımları ve sınırları (backend `PlanWarning.code`). Hangilerinin kullanıcıya gösterileceği
/// ekranın kararıdır; tanınmayan kod eşlemede atlanır (backend yeni kod ekleyebilir).
public enum RoutePlanWarning: String, Sendable, Hashable, CaseIterable {
    /// Yükselti verisi alınamadı; enerji düz yol varsayımıyla hesaplandı.
    case elevationUnavailable = "elevation_unavailable"
    /// Aracın tüketim verisi tahmini.
    case vehicleDataEstimated = "vehicle_data_estimated"
    /// Hava durumu hesaba katılmadı.
    case weatherNotModeled = "weather_not_modeled"
    /// İstasyonların canlı müsaitliği bilinmiyor.
    case liveAvailabilityUnknown = "live_availability_unknown"
    /// Rotada yavaş şarj cihazı kullanıldı.
    case slowChargersUsed = "slow_chargers_used"
    /// Başlangıç batarya seviyesi rezervin altında.
    case startBelowReserve = "start_below_reserve"
    /// Noktalar arasında karayolu yok.
    case noRoadRoute = "no_road_route"
    /// Ulaşılabilir şarj istasyonu yok.
    case noReachableCharger = "no_reachable_charger"
    /// Arama süresi doldu; bulunan en iyi plan döndü.
    case searchBudgetExhausted = "search_budget_exhausted"
    /// Aracın verisi eksik.
    case vehicleDataIncomplete = "vehicle_data_incomplete"
    /// Durak kısıtları birlikte sağlanamıyor.
    case constraintsUnsatisfiable = "constraints_unsatisfiable"
    /// Kısıttaki istasyon kullanılamıyor.
    case constraintStationUnavailable = "constraint_station_unavailable"
}
