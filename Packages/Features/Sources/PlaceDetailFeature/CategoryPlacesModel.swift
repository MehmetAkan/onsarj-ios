import Foundation
import Observation
import OnsarjDomain

/// Ana sayfadaki kategori çipinin listesi ("Yakındaki restoranlar"): bir noktanın çevresindeki o türdeki yerler.
///
/// Sonuçlar bellekte kalır, cihazda saklanmaz (K-29 ek notu). Hata ekranı bozmaz: mesaj ve "Tekrar dene" gösterilir.
@MainActor
@Observable
public final class CategoryPlacesModel {
    enum State: Equatable {
        case loading
        case loaded([NearbyPlace])
        case empty
        /// Yüklenemedi; `isOffline` ise mesaj bağlantıyı söyler.
        case failed(isOffline: Bool)
    }

    let category: PlaceCategory
    private(set) var state: State = .loading

    @ObservationIgnored private let center: GeoCoordinate
    @ObservationIgnored private let source: any PlaceCategorySearching

    /// - Parameters:
    ///   - category: Listelenen yer türü.
    ///   - center: Arama noktası: kullanıcının konumu, bilinmiyorsa harita merkezi.
    ///   - source: Yerlerin kaynağı.
    public init(category: PlaceCategory, center: GeoCoordinate, source: any PlaceCategorySearching) {
        self.category = category
        self.center = center
        self.source = source
    }

    /// Liste gösteriliyor mu; yenilemede eski liste yükleniyor göstergesine dönmez.
    private var isLoaded: Bool {
        if case .loaded = state { return true }
        return false
    }

    func load() async {
        if !isLoaded { state = .loading }
        do {
            let places = try await source.places(in: category, near: center)
            state = places.isEmpty ? .empty : .loaded(places)
        } catch is CancellationError {
            return
        } catch {
            state = .failed(isOffline: error as? PlaceSearchError == .offline)
        }
    }
}
