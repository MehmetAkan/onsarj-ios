import Foundation

/// Plan isteği: Hedefler'deki taslak, araç, sürüş profili, başlangıç yüzdesi, plan seçenekleri, durak kısıtları ve
/// kalkış anı.
///
/// Planlama backend'dedir (CLAUDE.md 3); istemci yalnızca isteği taşır.
public struct RoutePlanRequest: Sendable, Equatable {
    /// Sıralı noktalar: başlangıç, ara duraklar, hedef (R1'deki taslak).
    public let points: [RoutePoint]
    /// "Benim konumum"un o anki koordinatı. Taslakta konum yoksa `nil` olabilir.
    public let currentLocation: GeoCoordinate?
    public let vehicleID: Vehicle.ID
    public let drivingProfileID: DrivingProfile.ID
    /// Başlangıçtaki batarya yüzdesi (ana sayfadaki araç kartındaki değer), 0…100.
    public let startBatteryPercent: Int
    public let preferences: RoutePreferences
    /// Bu yolculuğun durak kısıtları ("Durağı düzenle").
    public var constraints: RoutePlanConstraints
    public let departureTime: Date
    /// Plan kayıtlı bir plandan açıldıysa kaydın kimliği: kısıt yokken plan kayıtlı girdiden
    /// (`POST /me/saved-plans/{id}/plans`) güncel araç ve başlangıç yüzdesiyle hesaplanır. Taslak değişince `nil`.
    public let savedPlanID: SavedPlan.ID?

    public init(
        draft: RouteDraft,
        currentLocation: GeoCoordinate?,
        vehicleID: Vehicle.ID,
        drivingProfileID: DrivingProfile.ID,
        startBattery: BatteryLevel,
        preferences: RoutePreferences,
        constraints: RoutePlanConstraints = .none,
        departureTime: Date,
        savedPlanID: SavedPlan.ID? = nil
    ) {
        self.points = draft.points
        self.currentLocation = currentLocation
        self.vehicleID = vehicleID
        self.drivingProfileID = drivingProfileID
        self.startBatteryPercent = startBattery.percent
        self.preferences = preferences
        self.constraints = constraints
        self.departureTime = departureTime
        self.savedPlanID = savedPlanID
    }

    /// Noktaların koordinatları; "Benim konumum" `currentLocation` ile çözülür. Çözülemeyen nokta varsa `nil`.
    public var resolvedCoordinates: [GeoCoordinate]? {
        let coordinates = points.compactMap { $0.coordinate(currentLocation: currentLocation) }
        return coordinates.count == points.count ? coordinates : nil
    }
}
