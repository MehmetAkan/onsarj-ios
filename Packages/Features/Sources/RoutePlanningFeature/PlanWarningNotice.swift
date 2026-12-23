import Foundation
import OnsarjDomain

/// Plan sonucunda kullanıcıya bildirilen uyarı: planda sorun anlatan uyarılardan en önemlisi.
///
/// Varsayım ve sınır bildiren uyarılar (hava durumu, tahmini araç verisi, canlı müsaitlik, yükselti, arama süresi)
/// gösterilmez; sürüşü etkileyen sorunlar gösterilir. Kısıt uyarıları (`constraint_*`) plan alınamadığında gelir ve
/// hata olarak işlenir; başarılı planda görünmez.
struct PlanWarningNotice: Equatable, Identifiable {
    enum Kind: CaseIterable {
        /// Başlangıç bataryası rezervin altında.
        case startBelowReserve
        /// Aracın verisi eksik; tahminler daha az kesin.
        case vehicleDataIncomplete
        /// Rotada yavaş şarj cihazı kullanıldı.
        case slowChargers
    }

    let id = UUID()
    let kind: Kind

    /// Gösterilecek bir uyarı yoksa `nil`; birden çoksa `Kind` sırasındaki ilk.
    init?(_ warnings: [RoutePlanWarning]) {
        guard let kind = Kind.allCases.first(where: { warnings.contains($0.warning) }) else { return nil }
        self.kind = kind
    }
}

extension PlanWarningNotice.Kind {
    /// Backend'deki karşılığı.
    var warning: RoutePlanWarning {
        switch self {
        case .startBelowReserve: .startBelowReserve
        case .vehicleDataIncomplete: .vehicleDataIncomplete
        case .slowChargers: .slowChargersUsed
        }
    }
}

extension PlanWarningNotice.Kind {
    /// Bildirimin başlığı.
    func message(_ locale: Locale) -> String {
        PlanTimelineText.localized("routePlanning.warning.\(key).message", locale: locale)
    }

    /// Bildirimin açıklaması: kullanıcı için ne anlama geldiği.
    func detail(_ locale: Locale) -> String {
        PlanTimelineText.localized("routePlanning.warning.\(key).detail", locale: locale)
    }

    private var key: String {
        switch self {
        case .startBelowReserve: "startBelowReserve"
        case .vehicleDataIncomplete: "vehicleDataIncomplete"
        case .slowChargers: "slowChargers"
        }
    }
}
