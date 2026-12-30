#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Favoriler (`/me/favorites`), oylar (`/stations/{id}/rating`) ve şarj sonucu (`/stations/{id}/charge-feedback`);
/// hal `FixtureStationUserState`'te.
///
/// Sözleşmedeki kurallar: bilinmeyen istasyon `404`, 1–5 dışındaki puan `422 validation_failed`, tekrarlanan ekleme ve
/// silme etkisiz (`204`). Şarj sonucunda `outcome` `ok | problem` dışında, `journey_id` boş ya da `kind` tanınmıyorsa
/// `422`; yanıt kaydedilmez (istasyon fixture'ı yolculukları bilmez, durak denetimi yapılmaz). Misafirin oy yazması
/// (`403 registration_required`) taklit edilmez; fixture oturumun türünü bilmez.
extension FixtureStationBackend {
    private static let favoriteIDIndex = 2
    private static let ratingIDIndex = 1

    var userRoutes: [FixtureTransport.Route] {
        [
            .init(.get, StationUserRequests.favoritesPath) { _ in await self.favorites() },
            .init(.put, StationUserRequests.favoritePath) { await self.setFavorite($0, true) },
            .init(.delete, StationUserRequests.favoritePath) { await self.setFavorite($0, false) },
            .init(.get, StationUserRequests.ratingPath) { await self.rating($0) },
            .init(.put, StationUserRequests.ratingPath) { await self.rate($0) },
            .init(.delete, StationUserRequests.ratingPath) { await self.removeRating($0) },
            .init(.post, StationUserRequests.chargeFeedbackPath) { self.chargeFeedback($0) },
        ]
    }

    /// Kaydın kullanıcıya göre alanları (`is_favorite`, `my_rating`, oy özeti) doldurulmuş hali.
    func personalized(_ record: StationDetailDTO) async -> StationDetailDTO {
        let id = record.summary.id ?? ""
        var record = record
        record.isFavorite = await userState.isFavorite(id)
        record.myRating = await userState.score(for: id)
        record.rating = await userState.rating(for: id, base: record.rating)
        return record
    }

    private func favorites() async -> FixtureTransport.Response {
        let ids = await userState.favoriteIDs
        let summaries = ids.compactMap { id in records.first { $0.summary.id == id }?.summary }
        return Self.encoded(StationSummaryListDTO(stations: summaries))
    }

    private func setFavorite(_ request: URLRequest, _ isFavorite: Bool) async -> FixtureTransport.Response {
        guard let id = stationID(in: request, at: Self.favoriteIDIndex) else { return .error(404, code: "not_found") }
        await userState.setFavorite(id, isFavorite)
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func rating(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let id = stationID(in: request, at: Self.ratingIDIndex), let record = record(id)
        else { return .error(404, code: "not_found") }
        return Self.encoded(StationRatingDTO(rating: await userState.rating(for: id, base: record.rating)))
    }

    private func rate(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let id = stationID(in: request, at: Self.ratingIDIndex), let record = record(id)
        else { return .error(404, code: "not_found") }
        guard let body = request.httpBody,
            let update = try? JSONDecoder().decode(StationRatingUpdateDTO.self, from: body),
            StationUserRequests.scoreRange.contains(update.score)
        else { return .error(422, code: "validation_failed") }
        await userState.setScore(update.score, for: id)
        let rating = await userState.rating(for: id, base: record.rating)
        return Self.encoded(StationRatingUpdateResultDTO(rating: rating, myRating: update.score))
    }

    private func removeRating(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let id = stationID(in: request, at: Self.ratingIDIndex) else { return .error(404, code: "not_found") }
        await userState.setScore(nil, for: id)
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func chargeFeedback(_ request: URLRequest) -> FixtureTransport.Response {
        guard stationID(in: request, at: Self.ratingIDIndex) != nil else { return .error(404, code: "not_found") }
        guard let body = request.httpBody,
            let feedback = try? JSONDecoder().decode(ChargeFeedbackDTO.self, from: body),
            !feedback.journeyID.isEmpty,
            [ChargeFeedbackDTO.ok, ChargeFeedbackDTO.problem].contains(feedback.outcome),
            feedback.kind.map({ StationReportKind(rawValue: $0) != nil }) ?? true
        else { return .error(422, code: "validation_failed") }
        return FixtureTransport.Response(status: 204, body: Data())
    }

    /// Yoldaki istasyon kimliği; kayıt yoksa `nil`. `/me/favorites/{id}` için son bölüm (`index` 2),
    /// `/stations/{id}/rating` ve `/stations/{id}/charge-feedback` için ikinci bölüm (`index` 1).
    private func stationID(in request: URLRequest, at index: Int) -> String? {
        let segments = FixtureTransport.pathSegments(of: request)
        guard segments.indices.contains(index) else { return nil }
        let id = segments[index]
        return record(id) == nil ? nil : id
    }

    private func record(_ id: String) -> StationDetailDTO? {
        records.first { $0.summary.id == id }
    }
}
#endif
