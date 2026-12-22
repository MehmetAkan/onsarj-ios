/// Planın hesaplandığı girdinin yolda yeniden kullanılan kısmı (API `Plan.request`): garaj aracı, rota tercihleri ve
/// bu yolculukta kaçınılan istasyonlar. Navigasyonda hedef değişince ("Buraya") yeni plan bunlarla istenir.
///
/// Sürüş profili yanıtta yoktur; backend yeni planda aracın o anki etkin profilini kullanır. Durak kısıtlarından
/// yalnızca kaçınılan istasyonlar taşınır: değiştirilen, sabitlenen duraklar ve durak süreleri eski rotaya bağlıdır.
public struct RoutePlanBasis: Sendable, Hashable {
    public let vehicleID: Vehicle.ID
    /// Hesabın kayıtlı tercihleri (kalıcı kaçınılan istasyonlar dahil).
    public let preferences: RoutePreferences
    /// Yalnızca bu yolculukta kaçınılan istasyonlar (`RoutePlanConstraints.avoidedStationIDs`).
    public let avoidedStationIDs: Set<Station.ID>

    public init(vehicleID: Vehicle.ID, preferences: RoutePreferences, avoidedStationIDs: Set<Station.ID> = []) {
        self.vehicleID = vehicleID
        self.preferences = preferences
        self.avoidedStationIDs = avoidedStationIDs
    }

    /// Yeni hedefin planına giden kısıtlar: yalnızca bu yolculukta kaçınılan istasyonlar.
    public var constraints: RoutePlanConstraints {
        RoutePlanConstraints(avoidedStationIDs: avoidedStationIDs)
    }
}
