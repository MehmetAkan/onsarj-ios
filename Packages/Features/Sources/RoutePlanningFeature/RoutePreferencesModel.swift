import Foundation
import Observation
import OnsarjDomain

/// Plan seçenekleri, şarj ağları ve ağ seçici sayfalarının paylaştığı durum.
///
/// Kaydet düğmesi yoktur: her değişiklik ekranda hemen görünür ve `saveDelay` sonra `RoutePreferencesStoring.save` ile
/// saklanır. Art arda değişiklikler birleşir: yeni değişiklik bekleyen ya da süren kaydı iptal eder, depoya her zaman
/// son hal gider. Saklanan hal ekrana yansır (backend düzeltebilir). Saklanamazsa ekran son saklanan hale döner ve
/// "Değişiklik kaydedilemedi" şeridi görünür (`saveFailure`).
///
/// Tercihler okunamazsa (`loadState == .failed`) sayfalar içerik yerine hata ve "Tekrar dene" gösterir; okunmadan
/// değişiklik yapılmaz (kaydı ezerdi).
///
/// Ağ adları kataloğdan çözülür ve burada tutulur; ağ seçicinin bulduğu ağların adları da eklenir.
/// Adı çözülemeyen kimlik listeden düşmez, `name(for:)` `nil` döner ve ekran "Bilinmeyen ağ" yazar.
/// Kalıcı kaçınılan istasyonlar da aynı biçimdedir: plandan eklenen istasyon bilinir, kayıttan okunanlar istasyon
/// deposundan çözülür; çözülemeyen "Bilinmeyen istasyon" olarak görünür ve kaldırılabilir.
@MainActor
@Observable
final class RoutePreferencesModel {
    enum LoadState: Equatable {
        case loading
        case loaded
        case failed
    }

    /// Kayıtların birleştirildiği bekleme süresi.
    static let defaultSaveDelay = Duration.milliseconds(500)

    private(set) var preferences = RoutePreferences.default
    private(set) var loadState = LoadState.loading
    /// Son kayıt başarısız oldu; şeridin kimliği, her başarısızlıkta yenidir. Şerit kapanınca `nil`.
    private(set) var saveFailure: UUID?
    /// Son saklanan (ya da okunan) hal; kayıt başarısız olursa ekran buna döner.
    private var confirmed = RoutePreferences.default
    private var networkNames: [ChargingNetwork.ID: String] = [:]
    private var stations: [Station.ID: Station] = [:]

    @ObservationIgnored private let store: any RoutePreferencesStoring
    @ObservationIgnored private let catalog: any ChargingNetworkCatalog
    @ObservationIgnored private let stationRepository: any StationRepository
    @ObservationIgnored private let saveDelay: Duration
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    @ObservationIgnored private var isLoading = false

    init(
        store: any RoutePreferencesStoring,
        catalog: any ChargingNetworkCatalog,
        stationRepository: any StationRepository,
        saveDelay: Duration = defaultSaveDelay
    ) {
        self.store = store
        self.catalog = catalog
        self.stationRepository = stationRepository
        self.saveDelay = saveDelay
    }

    /// Kayıtlı tercihler okundu mu; sayfalar içeriği okumadan sonra gösterir.
    var isLoaded: Bool {
        loadState == .loaded
    }

    /// Kayıtlı tercihleri okur ve listelerdeki ağların adlarını çözer. Okunduysa ya da okuma sürüyorsa bir şey
    /// yapmaz; okunamadıysa yeniden dener ("Tekrar dene").
    func load() async {
        guard !isLoaded, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        loadState = .loading
        do {
            let loaded = try await store.load()
            preferences = loaded
            confirmed = loaded
            loadState = .loaded
        } catch {
            loadState = .failed
            return
        }
        await resolveNames()
        await resolveStations()
    }

    /// "Değişiklik kaydedilemedi" şeridi kapandı.
    func dismissSaveFailure() {
        saveFailure = nil
    }

    /// Ağın adı; katalogda bulunamadıysa `nil`.
    func name(for networkID: ChargingNetwork.ID) -> String? {
        networkNames[networkID]
    }

    /// Kalıcı kaçınılan istasyon; çözülemediyse `nil`.
    func station(for stationID: Station.ID) -> Station? {
        stations[stationID]
    }

    /// Başka bir yerden (ağ seçici) öğrenilen ağ adlarını ekler.
    func remember(_ networks: [ChargingNetwork]) {
        for network in networks {
            networkNames[network.id] = network.name
        }
    }

    // MARK: - Değişiklikler

    func setChargeStops(_ strategy: ChargeStopStrategy) {
        update { $0.chargeStops = strategy }
    }

    func toggle(_ avoidance: RouteAvoidance) {
        update { $0.toggle(avoidance) }
    }

    func prefer(_ network: ChargingNetwork) {
        remember([network])
        update { $0.prefer(network.id) }
    }

    func avoid(_ network: ChargingNetwork) {
        remember([network])
        update { $0.avoid(network.id) }
    }

    func remove(_ networkID: ChargingNetwork.ID) {
        update { $0.remove(networkID) }
    }

    /// İstasyonu her yolculukta kaçınılanlara ekler ("Durağı düzenle" → "Her zaman").
    func avoidStation(_ station: Station) {
        stations[station.id] = station
        update { $0.avoidStation(station.id) }
    }

    func removeAvoidedStation(_ stationID: Station.ID) {
        update { $0.removeAvoidedStation(stationID) }
    }

    /// Bekleyen kaydın bitmesini bekler.
    func waitForPendingSave() async {
        await pendingSave?.value
    }

    /// Değişikliği ekrana uygular ve kaydı zamanlar. Okunmadan veya sonuç değişmediyse (ör. listede olmayan ağı
    /// kaldırmak) bir şey yapmaz.
    private func update(_ change: (inout RoutePreferences) -> Void) {
        guard isLoaded else { return }
        var updated = preferences
        change(&updated)
        guard updated != preferences else { return }
        preferences = updated
        pendingSave?.cancel()
        pendingSave = Task { await save(updated) }
    }

    /// `saveDelay` bekler ve saklar. Bu sırada yeni değişiklik geldiyse (görev iptal edildiyse) sonuç yok sayılır.
    private func save(_ updated: RoutePreferences) async {
        guard (try? await Task.sleep(for: saveDelay)) != nil else { return }
        do {
            let saved = try await store.save(updated)
            guard !Task.isCancelled else { return }
            confirmed = saved
            preferences = saved
        } catch {
            guard !Task.isCancelled else { return }
            preferences = confirmed
            saveFailure = UUID()
        }
    }

    /// Ad çözümü başarısız olursa adlar boş kalır; satırlar "Bilinmeyen ağ" ile görünür ve
    /// kaldırılabilir.
    private func resolveNames() async {
        let ids = preferences.preferredNetworks + preferences.avoidedNetworks
        let missing = ids.filter { networkNames[$0] == nil }
        guard !missing.isEmpty, let networks = try? await catalog.networks(withIDs: missing) else { return }
        remember(networks)
    }

    /// Kaçınılan istasyonları depodan tek tek çözer; çözülemeyen kimlik adsız kalır.
    private func resolveStations() async {
        for stationID in preferences.avoidedStationIDs where stations[stationID] == nil {
            if let detail = try? await stationRepository.stationDetail(stationID) {
                stations[stationID] = detail.station
            }
        }
    }
}
