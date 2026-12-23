import Foundation
import Observation
import OnsarjDomain

/// Oylar sayfasının durumu: topluluk özeti ve dağılımı, kullanıcının oyu.
///
/// Açılışta özet yüklenir; yüklenemezse hata ve "Tekrar dene". Oy vermeden önce hesap istenir (K-30): misafirde
/// kayıt/giriş modalı açılır, vazgeçilirse oy gönderilmez. Oy ve silme sunucu yanıtıyla güncellenir (iyimser değil),
/// sürerken yeni dokunuş yok sayılır. Her başarılı değişiklik detaya bildirilir (`RatingChanges`).
@MainActor
@Observable
final class StationRatingsModel {
    enum State: Equatable {
        case loading
        /// Özet ve dağılım; hiç oy yoksa `nil`.
        case loaded(RatingDistribution?)
        case failed
    }

    /// Bir oy işleminin sonucu; sayfa bildirimini buna göre gösterir.
    enum Outcome: Equatable {
        case saved
        case removed
        /// Misafir kayıt modalından vazgeçti; bildirim yok.
        case cancelled
    }

    let stationID: Station.ID
    private(set) var state: State = .loading
    /// Kullanıcının oyu (1–5); yoksa `nil`.
    private(set) var myRating: Int?
    /// Oy ya da silme isteği sürüyor.
    private(set) var isSaving = false

    @ObservationIgnored private let ratings: any StationRating
    @ObservationIgnored private let authorize: @MainActor () async -> Bool
    @ObservationIgnored private let changes: RatingChanges

    /// - Parameters:
    ///   - myRating: Detaydan bilinen oy.
    ///   - changes: Özet ya da oy değişti (detaydaki derecelendirme güncellenir).
    init(
        stationID: Station.ID,
        myRating: Int?,
        sources: StationDetailSources,
        changes: RatingChanges
    ) {
        self.stationID = stationID
        self.myRating = myRating
        ratings = sources.ratings
        authorize = sources.authorizeRating
        self.changes = changes
    }

    func load() async {
        state = .loading
        do {
            state = .loaded(try await ratings.rating(of: stationID))
        } catch {
            state = .failed
        }
    }

    /// Oy verir ya da değiştirir. Aynı oya dokunmak bir şey yapmaz.
    func rate(_ score: Int) async throws -> Outcome? {
        guard !isSaving, score != myRating, RatingDistribution.scores.contains(score) else { return nil }
        isSaving = true
        defer { isSaving = false }
        guard await authorize() else { return .cancelled }
        let distribution = try await ratings.rate(stationID, score: score)
        apply(distribution, myRating: score)
        return .saved
    }

    /// Kullanıcının oyunu siler; sonra özet yeniden okunur. Silindikten sonra özet okunamazsa sayfa "Tekrar dene"
    /// gösterir; silme yine başarılıdır.
    func removeRating() async throws -> Outcome? {
        guard !isSaving, myRating != nil else { return nil }
        isSaving = true
        defer { isSaving = false }
        try await ratings.removeRating(of: stationID)
        do {
            apply(try await ratings.rating(of: stationID), myRating: nil)
        } catch {
            myRating = nil
            changes.myRating(nil)
            state = .failed
        }
        return .removed
    }

    private func apply(_ distribution: RatingDistribution?, myRating: Int?) {
        state = .loaded(distribution)
        self.myRating = myRating
        changes.summary(distribution?.summary)
        changes.myRating(myRating)
    }
}

/// Oylar sayfasındaki değişikliklerin detaya bildirimi.
struct RatingChanges {
    /// Topluluk özeti değişti; hiç oy kalmadıysa `nil`.
    let summary: @MainActor (RatingSummary?) -> Void
    /// Kullanıcının oyu değişti; silindiyse `nil`.
    let myRating: @MainActor (Int?) -> Void
}
