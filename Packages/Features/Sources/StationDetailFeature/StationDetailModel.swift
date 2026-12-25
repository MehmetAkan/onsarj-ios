import Foundation
import Observation
import OnsarjDomain

/// İstasyon detay sayfasının durumu.
///
/// Sayfa pinden bilinen özetle (`Station`) açılır: başlık hemen görünür, detay ayrı istekle yüklenir.
/// Yükleme başarısız olursa hata gösterilir ve tekrar denenebilir. Favori düğmesi iyimser çalışır: dokununca hemen
/// değişir, istek başarısız olursa eski haline döner. Oylar sayfasında verilen oy detaydaki özete yansır.
@MainActor
@Observable
final class StationDetailModel {
    enum State: Equatable {
        case loading
        case loaded(StationDetail)
        case failed
    }

    let station: Station
    private(set) var state: State = .loading
    /// Favoride mi; detay yüklenene kadar `false`.
    private(set) var isFavorite = false
    /// Favori isteği sürüyor; ikinci dokunuş yok sayılır.
    private(set) var isUpdatingFavorite = false
    /// Derecelendirme özeti: detaydan gelir, oylar sayfasında değişince güncellenir.
    private(set) var rating: RatingSummary?
    /// Kullanıcının oyu (1–5): detaydan gelir, oylar sayfasında değişince güncellenir.
    private(set) var myRating: Int?

    @ObservationIgnored let sources: StationDetailSources

    /// - Parameters:
    ///   - station: Pinden bilinen özet.
    ///   - sources: Detay, favoriler ve oylar.
    init(station: Station, sources: StationDetailSources) {
        self.station = station
        self.sources = sources
    }

    var detail: StationDetail? {
        if case .loaded(let detail) = state { detail } else { nil }
    }

    func load() async {
        state = .loading
        do {
            let detail = try await sources.stations.stationDetail(station.id)
            isFavorite = detail.isFavorite
            rating = detail.rating
            myRating = detail.myRating
            state = .loaded(detail)
            await sources.history?.record(SearchHistoryEntry(station: detail))
        } catch {
            state = .failed
        }
    }

    /// Favori durumunu çevirir. Başarısızsa eski haline döner ve hata fırlatır (sayfa bildirimi gösterir).
    func toggleFavorite() async throws {
        guard detail != nil, !isUpdatingFavorite else { return }
        let target = !isFavorite
        isFavorite = target
        isUpdatingFavorite = true
        defer { isUpdatingFavorite = false }
        do {
            try await sources.favorites.setFavorite(station.id, target)
        } catch {
            isFavorite = !target
            throw error
        }
    }

    /// Oylar sayfasındaki değişiklikler (oy verildi ya da silindi) derecelendirme bölümüne yansır.
    var ratingChanges: RatingChanges {
        RatingChanges(
            summary: { [weak self] in self?.rating = $0 },
            myRating: { [weak self] in self?.myRating = $0 })
    }

    /// Paylaşım metni; adres yüklenmediyse adressiz.
    var shareText: String {
        StationShareText.text(for: station, address: detail?.fullAddress)
    }
}
