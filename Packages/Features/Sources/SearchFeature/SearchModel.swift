import Foundation
import Observation
import OnsarjDomain

/// Arama sayfasının durumu: sorgu, geçmiş, öneriler ve seçilen satırın çözülmesi.
///
/// İki hal vardır: **başlangıç** (sorgu `minimumQueryLength`'ten kısa; boşluklar sayılmaz) ve **yazma**. Yazarken
/// `debounce` kadar beklenir, sonra yer önerileri istenir (`SearchResults`; istasyon adıyla arama backend'de yok).
/// Seçim kipinde (`SearchMode.pick`) başlangıç halinde "Benim konumum" satırı da sunulabilir.
///
/// **Öneri hataları:** istek sınırı (429) ve arama servisi kapalı (503) listede "Arama şu an kullanılamıyor" ve
/// "Tekrar dene" olarak görünür (`isSearchUnavailable`). Diğer hatalar (geçersiz sorgu 422, bağlantı yok) sessizdir:
/// liste boş kalır.
///
/// **Kayıt kipi** (`SearchMode.save`): çözülen nokta seçilmez, kayıtlı yer olarak kaydedilir ve `onPlaceSaved`
/// çağrılır. Kayıt başarısızsa `saveFailure` (kırmızı bildirim) ve sayfa açık kalır. Başlangıç halinde ilk satır
/// "Haritada seç"tir; iğneyle seçilen nokta `savePicked(_:)` ile aynı yoldan kaydedilir.
///
/// **Seçim:** yer önerisi ve geçmiş kaydı çözülür (satırda ilerleme göstergesi), çözülemezse `resolveFailure`
/// (kırmızı bildirim).
/// Geçmişteki istasyon `stationDetail` ile yeniden alınır ve kaydı tazelenir (K-29: yerler geçmişe yazılmaz).
/// Backend istasyonu bulamazsa kayıt sessizce silinir: satır listeden kalkar, uyarı gösterilmez, sayfa açık kalır
/// (eski fixture kimliklerinden kalan kayıtlar; proje sahibinin kararı, API-4). Yerler geçmişe yazılmaz.
@MainActor
@Observable
final class SearchModel {
    enum Phase: Equatable {
        case initial
        case typing
    }

    /// Kayıt kipinde kaydın hatası; her başarısızlıkta yeni kimlik.
    struct SaveFailure: Equatable {
        let id = UUID()
        let error: SavedPlaceError
    }

    /// Önerilerin istendiği an: sorgu ya da "Tekrar dene" değişince yeniden istenir.
    struct SuggestionRequest: Equatable {
        let query: String
        let attempt: Int
    }

    /// Yazmayı bitirmeyi bekleme süresi.
    static let defaultDebounce = Duration.milliseconds(300)
    /// Aranan en kısa sorgu; sözleşmede `q` 2–200 karakter.
    static let minimumQueryLength = 2

    /// Sayfanın kipi.
    let mode: SearchMode
    /// Arama alanındaki metin.
    var query = ""
    private(set) var history: [SearchItem] = []
    private(set) var suggestions: [SearchItem] = []
    /// Konumu alınan satır; o sırada başka satır seçilemez.
    private(set) var resolvingRowID: SearchRow.ID?
    /// Seçilen yer alınamadı bildirimi; her başarısızlıkta yeni kimlik, kapanınca `nil`.
    private(set) var resolveFailure: UUID?
    /// Yer kaydedilemedi bildirimi (kayıt kipi); kapanınca `nil`.
    private(set) var saveFailure: SaveFailure?
    /// Kayıtlı yerler (çipler); yüklenemezse boş kalır ve çipler "Ev ekle", "İş ekle" olarak görünür.
    private(set) var savedPlaces: [SavedPlace] = []
    /// Yer kaydedildi bildirimi (çiplerden açılan kaydetmeden sonra); her kayıtta yeni kimlik.
    private(set) var savedNotice: UUID?
    /// Yer araması şu an kullanılamıyor (429, 503); listede uyarı ve "Tekrar dene".
    private(set) var isSearchUnavailable = false
    private var attempt = 0
    /// Kullanıcının son konumu; bilinmiyorsa `nil`.
    @ObservationIgnored private(set) var near: GeoCoordinate?
    /// Son arananlardaki uzaklıkların ölçüldüğü konum: sayfa açıkken ilk alınan konum. Her konum güncellemesinde
    /// liste yeniden çizilmesin diye bir kez yazılır.
    private(set) var distanceOrigin: GeoCoordinate?

    /// Kaynaklar; çiplerden açılan kaydetme araması da bunları kullanır.
    @ObservationIgnored let sources: SearchSources
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private let onSubmit: (String) -> Void
    @ObservationIgnored private let onSelect: (RoutePoint) -> Void
    @ObservationIgnored private let onSelectCurrentLocation: () -> Void
    @ObservationIgnored private let onPlaceSaved: (SavedPlace) -> Void

    init(
        mode: SearchMode = .browse,
        sources: SearchSources,
        debounce: Duration = defaultDebounce,
        onSubmit: @escaping (String) -> Void,
        onSelect: @escaping (RoutePoint) -> Void,
        onSelectCurrentLocation: @escaping () -> Void = {},
        onPlaceSaved: @escaping (SavedPlace) -> Void = { _ in }
    ) {
        self.mode = mode
        self.sources = sources
        self.debounce = debounce
        self.onSubmit = onSubmit
        self.onSelect = onSelect
        self.onSelectCurrentLocation = onSelectCurrentLocation
        self.onPlaceSaved = onPlaceSaved
    }

    var phase: Phase {
        trimmedQuery.count < Self.minimumQueryLength ? .initial : .typing
    }

    /// Arama alanında boşluktan başka bir şey yazılı mı (temizle düğmesi).
    var hasQuery: Bool {
        !trimmedQuery.isEmpty
    }

    var suggestionRequest: SuggestionRequest {
        SuggestionRequest(query: trimmedQuery, attempt: attempt)
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Sayfa açıldı: yeni arama oturumu başlar, geçmiş yüklenir.
    func start() async {
        await sources.places.beginSession()
        history = await sources.history.entries().map(SearchResults.item)
        if !isSaving {
            await loadSavedPlaces()
        }
    }

    // MARK: - Kayıtlı yerler

    /// Kayıtlı yerleri yükler. Hata sessizdir: çipler boş halde ("Ev ekle") kalır.
    func loadSavedPlaces() async {
        do {
            savedPlaces = try await sources.savedPlaces.savedPlaces()
        } catch {
            return
        }
    }

    /// Kayıtlı yer çipi: yer doğrudan seçilir (çözülmesi gerekmez). Ev ve işte ad türün adıdır.
    func select(_ place: SavedPlace) {
        guard resolvingRowID == nil else { return }
        onSelect(place.routePoint(named: SearchSavedPlaceText.name(of: place)))
    }

    /// Çiplerden açılan kaydetme bitti: liste yenilenir ve "Kaydedildi" gösterilir. Ev ya da işin yenisi eskisinin
    /// yerini alır.
    func placeSaved(_ place: SavedPlace) async {
        savedPlaces.removeAll { $0.id == place.id || (place.kind != .other && $0.kind == place.kind) }
        savedPlaces.append(place)
        savedNotice = UUID()
        await loadSavedPlaces()
    }

    /// Kayıtlı yer silinir: çip hemen kalkar; silinemezse geri gelir ve kırmızı bildirim çıkar.
    func deleteSaved(_ place: SavedPlace) async {
        let previous = savedPlaces
        savedPlaces.removeAll { $0.id == place.id }
        do {
            try await sources.savedPlaces.delete(place.id)
        } catch {
            savedPlaces = previous
            saveFailure = SaveFailure(error: error as? SavedPlaceError ?? .unavailable)
        }
    }

    func dismissSavedNotice() {
        savedNotice = nil
    }

    /// Konum akışını dinler; son konum yer önerilerinde, ilk konum son arananların uzaklığında kullanılır. Sayfa
    /// kapanınca görevle biter.
    func trackLocation() async {
        for await location in sources.locationUpdates() {
            let coordinate = GeoCoordinate(
                latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
            near = coordinate
            if distanceOrigin == nil { distanceOrigin = coordinate }
        }
    }

    /// Sorguya göre önerileri yeniler. Sorgu kısaysa istek atılmaz. Bekleme sırasında veya yanıt gelene kadar sorgu
    /// değiştiyse (görev iptal edildiyse) eski yanıt yok sayılır.
    func refreshSuggestions() async {
        let query = trimmedQuery
        guard query.count >= Self.minimumQueryLength else {
            suggestions = []
            isSearchUnavailable = false
            return
        }
        guard (try? await Task.sleep(for: debounce)) != nil else { return }
        let result: Result<[PlaceSuggestion], PlaceSearchError>
        do {
            result = .success(try await sources.places.suggestions(for: query, near: near))
        } catch {
            result = .failure(error as? PlaceSearchError ?? .unavailable)
        }
        guard !Task.isCancelled, query == trimmedQuery else { return }
        switch result {
        case .success(let places):
            suggestions = places.map(SearchResults.item)
            isSearchUnavailable = false
        case .failure(let error):
            suggestions = []
            isSearchUnavailable = error == .rateLimited || error == .unavailable
        }
    }

    /// "Tekrar dene": aynı sorgunun önerileri yeniden istenir.
    func retrySuggestions() {
        attempt += 1
    }

    /// Temizle düğmesi: sayfa başlangıç haline döner.
    func clear() {
        query = ""
        suggestions = []
        isSearchUnavailable = false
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
        case .place(let id):
            // Ev, iş ya da yer kaydederken seçilen yer "Son arananlar"a yazılmaz; kayıtlı yerlerde zaten durur.
            let recordsHistory = !isSaving
            await resolve(item.id) { [places = sources.places, history = sources.history] in
                let point = try await places.resolve(id)
                if recordsHistory, let entry = SearchHistoryEntry(place: point, id: id) { await history.record(entry) }
                return point
            }
        case .history(let entry):
            await resolve(item.id) { [stations = sources.stations, history = sources.history] in
                switch entry.target {
                case .station(let id):
                    let detail = try await stations.stationDetail(id)
                    await history.record(SearchHistoryEntry(station: detail))
                    return RoutePoint(kind: .station(detail.station))
                case .place:
                    guard let point = SearchResults.point(for: entry) else { throw PlaceSearchError.notFound }
                    await history.record(entry)
                    return point
                }
            }
        }
    }

    func dismissResolveFailure() {
        resolveFailure = nil
    }

    func dismissSaveFailure() {
        saveFailure = nil
    }

    private func resolve(_ rowID: SearchRow.ID, _ work: @Sendable () async throws -> RoutePoint) async {
        resolvingRowID = rowID
        defer { resolvingRowID = nil }
        let point: RoutePoint
        do {
            point = try await work()
        } catch is CancellationError {
            return
        } catch StationRepositoryError.stationNotFound {
            await deleteHistory(rowID)
            return
        } catch {
            resolveFailure = UUID()
            return
        }
        if case .save(let kind) = mode {
            await save(point, as: kind)
        } else {
            onSelect(point)
        }
    }

    /// Kayıt kipi: haritada iğneyle seçilen nokta kaydedilir. Başarısızsa `saveFailure`.
    func savePicked(_ point: RoutePoint) async {
        guard case .save(let kind) = mode else { return }
        await save(point, as: kind)
    }

    /// "Haritada seç" satırı: yalnızca kayıt kipinde ve başlangıç halinde.
    var showsChooseOnMap: Bool {
        isSaving && phase == .initial
    }

    /// Kayıt kipi: noktayı bu türde kaydeder. Ad noktanın adı, adres alt satırıdır.
    private func save(_ point: RoutePoint, as kind: SavedPlace.Kind) async {
        guard let coordinate = point.coordinate, let name = point.displayName else {
            saveFailure = SaveFailure(error: .unavailable)
            return
        }
        do {
            let place = try await sources.savedPlaces.save(
                kind, name: name, address: point.subtitle, coordinate: coordinate)
            onPlaceSaved(place)
        } catch {
            saveFailure = SaveFailure(error: error as? SavedPlaceError ?? .unavailable)
        }
    }

    /// Kayıt kipinde mi.
    var isSaving: Bool {
        if case .save = mode { return true }
        return false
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
