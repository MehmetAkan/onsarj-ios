import DesignSystem
import Foundation
import Observation
import OnsarjDomain

/// Plan sonucundaki "Kaydet": alternatiflerin kaydedilme durumu ve kayıt isteği (`SavedPlans`).
///
/// Kaydedilen alternatifin kartındaki yer imi dolar ve yeşil bildirim çıkar. Kayıt başarısızsa hata metni ad
/// modalında gösterilir, modal açık kalır (sınır doldu, planın süresi doldu, bağlantı yok). Aynı anda tek kayıt
/// sürer; kayıt sürerken ikinci istek yok sayılır.
@MainActor
@Observable
final class PlanSaveModel {
    private(set) var savedIDs: Set<RoutePlan.ID> = []
    private(set) var savingID: RoutePlan.ID?
    var toast: StatusToast?

    @ObservationIgnored private let source: any SavedPlans

    init(source: any SavedPlans) {
        self.source = source
    }

    func isSaved(_ plan: RoutePlan) -> Bool {
        savedIDs.contains(plan.id)
    }

    /// - Returns: Başarısızsa ad modalında gösterilecek hata metni; başarılıysa ya da başka kayıt sürüyorsa `nil`.
    func save(_ plan: RoutePlan, name: String) async -> String? {
        guard savingID == nil else { return nil }
        savingID = plan.id
        defer { savingID = nil }
        do {
            _ = try await source.save(plan.id, name: name)
            savedIDs.insert(plan.id)
            toast = .success(
                Self.localized("routePlanning.save.done"), detail: Self.localized("routePlanning.save.done.detail"))
            return nil
        } catch let error as SavedPlanError {
            return Self.message(for: error)
        } catch {
            return Self.localized("routePlanning.save.failed")
        }
    }

    static func message(for error: SavedPlanError) -> String {
        switch error {
        case .listFull: localized("routePlanning.save.listFull")
        case .planExpired, .notFound: localized("routePlanning.save.expired")
        case .invalidName:
            String(
                format: localized("routePlanning.save.nameInvalid"), locale: .current, SavedPlan.maximumNameLength)
        case .offline: localized("routePlanning.save.offline")
        case .registrationRequired, .unavailable: localized("routePlanning.save.failed")
        }
    }

    private static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }
}
