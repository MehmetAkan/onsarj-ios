/// Kullanıcının plandaki duraklara koyduğu kısıtlar ("Durağı düzenle"). Yalnızca bu yolculuk içindir; kalıcı
/// kaçınılan istasyonlar `RoutePreferences.avoidedStationIDs`'tedir. Planlayıcı (backend) bunlara uyar ve sonraki
/// durakları ve yüzdeleri yeniden hesaplar.
public struct RoutePlanConstraints: Sendable, Hashable {
    /// Kısıtsız plan.
    public static let none = RoutePlanConstraints()

    /// Değiştirilen duraklar: planda özgün istasyon yerine seçilen istasyon kullanılır.
    public var replacedStops: [StopReplacement]
    /// Bu yolculukta kullanılmayacak istasyonlar.
    public var avoidedStationIDs: Set<Station.ID>
    /// Planda mutlaka kalacak istasyonlar.
    public var pinnedStationIDs: Set<Station.ID>
    /// İstasyonda en az mola süresi (dk); şarj daha kısa sürse de bu kadar beklenir.
    public var minimumStopMinutes: [Station.ID: Int]
    /// İstasyondan çıkış yüzdesi (0…100); planın şarj hedefinin yerine geçer.
    public var departureTargetPercent: [Station.ID: Int]
    /// Açıksa yolun karşı yönündeki (U dönüşü gerektiren) istasyonlar kullanılmaz.
    public var sameSideOnly: Bool

    public init(
        replacedStops: [StopReplacement] = [],
        avoidedStationIDs: Set<Station.ID> = [],
        pinnedStationIDs: Set<Station.ID> = [],
        minimumStopMinutes: [Station.ID: Int] = [:],
        departureTargetPercent: [Station.ID: Int] = [:],
        sameSideOnly: Bool = false
    ) {
        self.replacedStops = replacedStops
        self.avoidedStationIDs = avoidedStationIDs
        self.pinnedStationIDs = pinnedStationIDs
        self.minimumStopMinutes = minimumStopMinutes
        self.departureTargetPercent = departureTargetPercent
        self.sameSideOnly = sameSideOnly
    }

    /// Durağı değiştirir. Özgün istasyon daha önce başka bir istasyonla değiştirildiyse o kayıt güncellenir; böylece
    /// zincir ("A yerine B", sonra "B yerine C") tek kayda ("A yerine C") iner. Seçilen istasyon kaçınılanlardan
    /// çıkar.
    public mutating func replace(_ original: Station.ID, with replacement: Station.ID) {
        if let index = replacedStops.firstIndex(where: { $0.replacementStationID == original }) {
            let first = replacedStops[index].originalStationID
            replacedStops[index] = StopReplacement(originalStationID: first, replacementStationID: replacement)
        } else {
            replacedStops.removeAll { $0.originalStationID == original }
            replacedStops.append(StopReplacement(originalStationID: original, replacementStationID: replacement))
        }
        replacedStops.removeAll { $0.originalStationID == $0.replacementStationID }
        avoidedStationIDs.remove(replacement)
    }

    /// İstasyondan bu yolculukta kaçınır; onu seçen değiştirme kaydı kalkar (planlayıcı yeni durak seçer).
    public mutating func avoid(_ stationID: Station.ID) {
        avoidedStationIDs.insert(stationID)
        replacedStops.removeAll { $0.replacementStationID == stationID }
        pinnedStationIDs.remove(stationID)
    }
}

/// Bir durağın değiştirilmesi: planda `originalStationID` yerine `replacementStationID` kullanılır.
public struct StopReplacement: Sendable, Hashable {
    public let originalStationID: Station.ID
    public let replacementStationID: Station.ID

    public init(originalStationID: Station.ID, replacementStationID: Station.ID) {
        self.originalStationID = originalStationID
        self.replacementStationID = replacementStationID
    }
}
