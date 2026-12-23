import Observation
import OnsarjDomain

/// Yer kartının ayrıntı bölümünün durumu: ayrıntı backend'den bir kez istenir (`GET /places/details`), saklanmaz.
@MainActor
@Observable
final class PlaceDetailsModel {
    enum State: Equatable {
        /// İstek sürüyor.
        case loading
        case loaded(PlaceDetails)
        /// Eşleşme yok, hata, bağlantı yok ya da gösterilecek bilgi yok: bölüm boş kalır.
        case unavailable
    }

    private(set) var state = State.loading
    /// Yüklenemeyen fotoğraflar; şeritten sessizce çıkarılır.
    private(set) var failedPhotos: Set<PlacePhoto> = []
    private let name: String?
    private let coordinate: GeoCoordinate?
    private let provider: any PlaceDetailsProviding

    init(point: RoutePoint, provider: any PlaceDetailsProviding) {
        name = point.displayName.flatMap { $0.isEmpty ? nil : $0 }
        coordinate = point.coordinate
        self.provider = provider
    }

    /// Ayrıntıyı ister. Adı ya da konumu olmayan noktada (istasyon, kullanıcının konumu) istek atılmaz.
    func load() async {
        guard let name, let coordinate else {
            state = .unavailable
            return
        }
        do {
            let details = try await provider.details(name: name, coordinate: coordinate)
            state = details.hasContent ? .loaded(details) : .unavailable
        } catch is CancellationError {
            return
        } catch {
            state = .unavailable
        }
    }

    /// Gösterilecek fotoğraflar (yüklenemeyenler hariç).
    var visiblePhotos: [PlacePhoto] {
        guard case .loaded(let details) = state else { return [] }
        return details.photos.filter { !failedPhotos.contains($0) }
    }

    func photoFailed(_ photo: PlacePhoto) {
        failedPhotos.insert(photo)
    }
}
