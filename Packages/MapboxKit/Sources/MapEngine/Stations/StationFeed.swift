import Foundation
import Observation
import OnsarjDomain

/// Haritada gösterilecek istasyonlar ya da backend'in kümeleri: kamera durdukça görünen bölge için depodan ister.
///
/// - **Bekleme:** Kamera durduktan `debounce` sonra istenir; arada kamera yeniden durursa önceki istek iptal edilir,
///   yalnızca sonuncusu gider.
/// - **Bölge önbelleği:** Görünen bölge `requestScale` katı genişletilerek istenir. Kümesiz alınan bölgeler (son
///   `rememberedRegionCount` bölge) yakınlaşmadan bağımsızdır: içinde kalan görünüm için yeniden istenmez, eldeki
///   istasyonlar gösterilir (kümeleri harita kendisi kurar). Kümeli alınan bölge yalnızca aynı tam sayı yakınlaşmada
///   geçerlidir: yakınlaşınca kümeler bölünür, yeniden istenir.
/// - **Eşik:** Yakınlaşma `minimumRequestZoom`'un altındaysa istek atılmaz, eldeki görünüm kalır. Backend 1500'ü aşan
///   eşleşmeyi kümelediği için ülke ölçeğinde de istek atılabilir; Türkiye iPhone ekranına ~5,5'te sığar. Daha uzakta
///   görünüm komşu ülkeleri kapsar, kümeler tek bir lekeye döner ve istek boşa gider (proje sahibinin kararı, API-4).
/// - Alınan istasyonlar kimliğe göre birleştirilir. Hata kullanıcıya gösterilmez; o bölge alınmamış sayılır ve kamera
///   yeniden durunca tekrar denenir.
///
/// Telefondaki ana harita ve araç ekranı (CarPlay) aynı yükleyiciyi kullanır; her harita kendi örneğini tutar.
@MainActor
@Observable
public final class StationFeed {
    /// İstek atılan en uzak yakınlaşma.
    static let minimumRequestZoom: Double = 5
    /// İstenen bölgenin görünen bölgeye oranı; küçük kaydırmalar yeni istek gerektirmez.
    static let requestScale: Double = 1.5
    /// Bellekte tutulan alınmış bölge sayısı (kümesiz ve kümeli ayrı ayrı).
    static let rememberedRegionCount = 8
    /// Kamera durduktan sonra istekten önceki bekleme.
    public static let defaultDebounce: Duration = .milliseconds(300)

    /// Haritada çizilecek istasyonlar; backend kümeleri gösterilirken boş.
    public private(set) var stations: [Station] = []
    /// Backend'in kümeleri; istasyonlar gösterilirken boş.
    public private(set) var clusters: [StationCluster] = []

    private struct ClusterRegion {
        let box: GeoBoundingBox
        let zoom: Int
        let clusters: [StationCluster]
    }

    @ObservationIgnored private let repository: any StationRepository
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private var stationRegions: [GeoBoundingBox] = []
    @ObservationIgnored private var clusterRegions: [ClusterRegion] = []
    @ObservationIgnored private var known: [Station] = []
    @ObservationIgnored private var knownIDs: Set<Station.ID> = []
    /// Bekleyen istek; testler (bu paketin ve haritayı kullanan özelliklerin) sonucunu bekleyebilsin diye görünür.
    @ObservationIgnored public private(set) var pendingLoad: Task<Void, Never>?

    public init(repository: any StationRepository, debounce: Duration = StationFeed.defaultDebounce) {
        self.repository = repository
        self.debounce = debounce
    }

    /// Alınmış istasyonlardan kimliği verilen; kümeler gösterilirken de bulunur.
    public func station(withID id: Station.ID) -> Station? {
        known.first { $0.id == id }
    }

    /// Kamera durdu; görünen bölge `visible`, yakınlaşma `zoom`.
    public func cameraDidIdle(_ visible: GeoBoundingBox, zoom: Double) {
        pendingLoad?.cancel()
        pendingLoad = nil
        guard zoom >= Self.minimumRequestZoom else { return }
        if stationRegions.contains(where: { $0.contains(visible) }) {
            show(stations: known)
            return
        }
        let level = Int(zoom.rounded(.down))
        if let cached = clusterRegions.first(where: { $0.zoom == level && $0.box.contains(visible) }) {
            show(clusters: cached.clusters)
            return
        }
        let region = visible.scaled(by: Self.requestScale)
        pendingLoad = Task { [weak self, debounce] in
            do {
                try await Task.sleep(for: debounce)
                try await self?.load(region, zoom: zoom)
            } catch {
                return
            }
        }
    }

    private func load(_ region: GeoBoundingBox, zoom: Double) async throws {
        let content = try await repository.stationMap(in: region, zoom: zoom)
        try Task.checkCancellation()
        switch content {
        case .stations(let loaded):
            Self.remember(region, in: &stationRegions)
            let new = loaded.filter { !knownIDs.contains($0.id) }
            knownIDs.formUnion(new.map(\.id))
            known.append(contentsOf: new)
            show(stations: known)
        case .clusters(let loaded):
            Self.remember(
                ClusterRegion(box: region, zoom: Int(zoom.rounded(.down)), clusters: loaded), in: &clusterRegions)
            show(clusters: loaded)
        }
    }

    private func show(stations: [Station]) {
        if !clusters.isEmpty { clusters = [] }
        if self.stations != stations { self.stations = stations }
    }

    private func show(clusters: [StationCluster]) {
        if !stations.isEmpty { stations = [] }
        if self.clusters != clusters { self.clusters = clusters }
    }

    private static func remember<Region>(_ region: Region, in regions: inout [Region]) {
        regions.append(region)
        if regions.count > rememberedRegionCount {
            regions.removeFirst()
        }
    }
}
