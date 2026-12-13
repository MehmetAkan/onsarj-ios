import Foundation
import Observation
import OnsarjDomain

/// İstasyon detay sayfasının durumu.
///
/// Sayfa pinden bilinen özetle (`Station`) açılır: başlık hemen görünür, detay ayrı istekle yüklenir.
/// Yükleme başarısız olursa hata gösterilir ve tekrar denenebilir.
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

    @ObservationIgnored private let repository: any StationRepository

    /// - Parameters:
    ///   - station: Pinden bilinen özet.
    ///   - repository: Detayın kaynağı.
    init(station: Station, repository: any StationRepository) {
        self.station = station
        self.repository = repository
    }

    var detail: StationDetail? {
        if case .loaded(let detail) = state { detail } else { nil }
    }

    func load() async {
        state = .loading
        do {
            state = .loaded(try await repository.stationDetail(station.id))
        } catch {
            state = .failed
        }
    }

    /// Paylaşım metni; adres yüklenmediyse adressiz.
    var shareText: String {
        StationShareText.text(for: station, address: detail?.fullAddress)
    }
}
