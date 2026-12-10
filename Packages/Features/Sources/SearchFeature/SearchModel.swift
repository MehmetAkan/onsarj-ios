import Foundation
import Observation
import OnsarjDomain

/// Arama sayfasının durumu: sorgu, geçmiş, öneriler ve seçilen satırın çözülmesi.
///
/// İki hal vardır: **başlangıç** (sorgu boş veya yalnızca boşluk) ve **yazma**. Yazarken `debounce` kadar
/// beklenir, sonra istasyonlar ve yer önerileri **birlikte** istenir; biri hata verirse diğeri gösterilir
/// (`SearchResults`). Seçim kipinde (`SearchMode.pick`) başlangıç halinde "Benim konumum" satırı da sunulabilir.
///
/// **Seçim:** istasyon doğrudan rota noktasıdır; yer önerisi ve geçmiş kaydı çözülür (satırda ilerleme
/// göstergesi), çözülemezse `showsResolveError`. Seçilen istasyon geçmişe yazılır (K-29: yerler yazılmaz).
@MainActor
@Observable
final class SearchModel {
    enum Phase: Equatable {
        case initial
        case typing
    }

    /// Yazmayı bitirmeyi bekleme süresi.
    static let defaultDebounce = Duration.milliseconds(300)

    /// Sayfanın kipi.
    let mode: SearchMode
    /// Arama alanındaki metin.
    var query = ""
    private(set) var history: [SearchItem] = []
    private(set) var suggestions: [SearchItem] = []
    /// Konumu alınan satır; o sırada başka satır seçilemez.
    private(set) var resolvingRowID: SearchRow.ID?
    /// Seçilen yer alınamadı uyarısı.
    var showsResolveError = false
    /// Kullanıcının son konumu; bilinmiyorsa `nil`.
    @ObservationIgnored private(set) var near: GeoCoordinate?

    @ObservationIgnored private let sources: SearchSources
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private let onSubmit: (String) -> Void
    @ObservationIgnored private let onSelect: (RoutePoint) -> Void
    @ObservationIgnored private let onSelectCurrentLocation: () -> Void

    init(
        mode: SearchMode = .browse,
        sources: SearchSources,
        debounce: Duration = defaultDebounce,
        onSubmit: @escaping (String) -> Void,
        onSelect: @escaping (RoutePoint) -> Void,
        onSelectCurrentLocation: @escaping () -> Void = {}
    ) {
        self.mode = mode
        self.sources = sources
        self.debounce = debounce
        self.onSubmit = onSubmit
        self.onSelect = onSelect
        self.onSelectCurrentLocation = onSelectCurrentLocation
    }

    var phase: Phase {
        trimmedQuery.isEmpty ? .initial : .typing
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Sayfa açıldı: yeni arama oturumu başlar, geçmiş yüklenir.
    func start() async {
        await sources.places.beginSession()
        history = await sources.history.entries().map(SearchResults.item)
    }

    /// Konum akışını dinler; son konum yer önerilerinde kullanılır. Sayfa kapanınca görevle biter.
    func trackLocation() async {
        for await location in sources.locationUpdates() {
            near = GeoCoordinate(
                latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        }
    }

    /// Sorguya göre önerileri yeniler. Bekleme sırasında veya yanıt gelene kadar sorgu değiştiyse (görev iptal
    /// edildiyse) eski yanıt yok sayılır.
    func refreshSuggestions() async {
        let query = trimmedQuery
        guard !query.isEmpty else {
            suggestions = []
            return
        }
        guard (try? await Task.sleep(for: debounce)) != nil else { return }
        let (stationSource, placeSource, near) = (sources.stations, sources.places, near)
        async let stations = try? stationSource.searchStations(matching: query, limit: SearchResults.stationLimit)
        async let places = try? placeSource.suggestions(for: query, near: near)
        let items = SearchResults.items(stations: await stations ?? [], places: await places ?? [])
        guard !Task.isCancelled, query == trimmedQuery else { return }
        suggestions = items
    }

    /// Temizle düğmesi: sayfa başlangıç haline döner.
    func clear() {
        query = ""
        suggestions = []
    }

    /// "Ara" düğmesi veya klavyenin arama tuşu. Boş sorguda bir şey yapmaz.
    func submit() {
        let query = trimmedQuery
        guard !query.isEmpty else { return }
        onSubmit(query)
    }

    /// Satır seçildi: rota noktasına çözülür ve bildirilir. Başka satır çözülürken yok sayılır.
    func select(_ item: SearchItem) async {
        guard resolvingRowID == nil else { return }
        switch item.target {
        case .station(let station):
            await sources.history.record(SearchResults.entry(for: station))
            onSelect(RoutePoint(kind: .station(station)))
        case .place(let id):
            await resolve(item.id) { [places = sources.places] in try await places.resolve(id) }
        case .history(let entry):
            await resolve(item.id) { [stations = sources.stations, history = sources.history] in
                switch entry.target {
                case .station(let id):
                    let station = try await stations.stationDetail(id).station
                    await history.record(SearchResults.entry(for: station))
                    return RoutePoint(kind: .station(station))
                }
            }
        }
    }

    private func resolve(_ rowID: SearchRow.ID, _ work: @Sendable () async throws -> RoutePoint) async {
        resolvingRowID = rowID
        defer { resolvingRowID = nil }
        do {
            onSelect(try await work())
        } catch is CancellationError {
            return
        } catch {
            showsResolveError = true
        }
    }

    /// "Benim konumum" satırı görünür mü: yalnızca seçim kipinde, sunuluyorsa ve başlangıç halinde.
    var showsCurrentLocation: Bool {
        guard case .pick(_, let offersCurrentLocation) = mode else { return false }
        return offersCurrentLocation && phase == .initial
    }

    func selectCurrentLocation() {
        onSelectCurrentLocation()
    }

    /// Geçmiş satırı silinir; satır listeden hemen kalkar, kayıt depodan silinir.
    func deleteHistory(_ id: SearchRow.ID) async {
        guard let item = history.first(where: { $0.id == id }), case .history(let entry) = item.target else {
            return
        }
        history.removeAll { $0.id == id }
        await sources.history.remove(entry.target)
    }
}
