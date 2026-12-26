import Foundation
import Observation
import OnsarjDomain

/// Ana sayfadan istenen yer türü araması ("Camiler"): kategori kartı ya da aramadaki kategori seçildi. Her istek
/// yeni bir kimlik taşır; aynı kategori yeniden istenince arama yinelenir. İsteği uygulama katmanı verir, aramayı
/// ekran yapar (aranacak nokta haritanın görünen ortasıdır).
public struct HomePlaceRequest: Equatable, Sendable {
    public let category: PlaceCategory
    let id = UUID()

    public init(category: PlaceCategory) {
        self.category = category
    }
}

/// Ana sayfada yer türüyle arama: sonuçlar liste olarak değil haritada pin ve adla gösterilir.
///
/// Arama haritanın görünen ortasının çevresinde yapılır (`GET /places/categories/{category}`, tek istek); harita
/// henüz durmadıysa kullanıcının konumu. Sonuçlar bellekte kalır, cihazda saklanmaz (K-29 ek notu). Hata ekranı
/// bozmaz: etiket mesajı ve "Tekrar dene"yi gösterir.
@MainActor
@Observable
final class HomePlaceSearch {
    enum Phase: Equatable {
        case idle
        case loading
        case loaded
        /// Bu bölgede bu türde yer yok.
        case empty
        case failed(isOffline: Bool)
    }

    private(set) var category: PlaceCategory?
    private(set) var phase = Phase.idle
    private(set) var results: [NearbyPlace] = []

    @ObservationIgnored private let source: (any PlaceCategorySearching)?
    /// Son aramanın noktası; "Tekrar dene" aynı noktada arar.
    @ObservationIgnored private var center: GeoCoordinate?
    /// Her aramada artar; temizlenen ya da yerine yenisi başlayan aramanın sonucu yok sayılır.
    @ObservationIgnored private var generation = 0

    /// - Parameter source: Yer türüyle arama; `nil` ise (önizleme) arama yapılmaz.
    init(source: (any PlaceCategorySearching)?) {
        self.source = source
    }

    /// Aramanın sonucu haritada gösteriliyor ya da bekleniyor.
    var isActive: Bool { category != nil }

    func search(_ category: PlaceCategory, near center: GeoCoordinate) async {
        generation += 1
        let current = generation
        self.category = category
        self.center = center
        phase = .loading
        results = []
        guard let source else { return }
        do {
            let found = try await source.places(in: category, near: center)
            guard current == generation else { return }
            results = found
            phase = found.isEmpty ? .empty : .loaded
        } catch is CancellationError {
            return
        } catch {
            guard current == generation else { return }
            phase = .failed(isOffline: error as? PlaceSearchError == .offline)
        }
    }

    func retry() async {
        guard let category, let center else { return }
        await search(category, near: center)
    }

    /// Arama kapanır, pinler kalkar.
    func clear() {
        generation += 1
        category = nil
        center = nil
        phase = .idle
        results = []
    }

    /// Pine dokunulan yerin kartı için noktası.
    func point(forPlaceID id: String) -> RoutePoint? {
        results.first { $0.id == id }?.routePoint
    }
}
