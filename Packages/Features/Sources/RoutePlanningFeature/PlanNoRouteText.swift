import Foundation
import Localization
import OnsarjDomain

/// "Plan bulunamadı" mesajı. Backend karayolu sorununun nedenini ve sorunlu noktayı verdiyse (`PlanWarning.reason`,
/// `waypoint_index`) mesaj ikisini de söyler ("Hedef yola bağlanamıyor…"); neden bilinmiyorsa genel mesaj gösterilir.
///
/// Nokta sırası taslağın sırasıdır: 0 başlangıç, ardından ara noktalar, en sonda hedef. Sıra bilinmiyorsa ya da
/// taslağın dışındaysa nokta yerine "Bir nokta" yazılır.
enum PlanNoRouteText {
    static func message(for problem: NoRoadRoute, pointCount: Int, locale: Locale = .current) -> String {
        guard let reason = problem.reason else { return localized("routePlanning.error.noRoute", locale: locale) }
        let point = pointName(problem.pointIndex, pointCount: pointCount, locale: locale)
        switch reason {
        case .tooFarFromRoad:
            return format("routePlanning.error.noRoute.tooFarFromRoad", point, locale: locale)
        case .outsideServiceArea:
            return format("routePlanning.error.noRoute.outsideServiceArea", point, locale: locale)
        case .noRoadConnection:
            // Karayolu iki nokta arasında yoksa sıra ilk noktanındır; hedef ya da bilinmeyen sıra çifti belirtmez.
            guard let index = problem.pointIndex, index < pointCount - 1 else {
                return localized("routePlanning.error.noRoute.noRoadConnection.anyPoints", locale: locale)
            }
            return format("routePlanning.error.noRoute.noRoadConnection", point, locale: locale)
        }
    }

    /// "Başlangıç noktası", "Hedef", "2. ara nokta" ya da "Bir nokta".
    static func pointName(_ index: Int?, pointCount: Int, locale: Locale = .current) -> String {
        guard let index, (0..<pointCount).contains(index) else {
            return localized("routePlanning.error.noRoute.point.unknown", locale: locale)
        }
        if index == 0 { return localized("routePlanning.error.noRoute.point.origin", locale: locale) }
        if index == pointCount - 1 { return localized("routePlanning.error.noRoute.point.destination", locale: locale) }
        return String(
            format: localized("routePlanning.error.noRoute.point.via", locale: locale), locale: locale, index)
    }

    private static func localized(_ key: String, locale: Locale) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj, locale: locale)
    }

    private static func format(_ key: String, _ argument: String, locale: Locale) -> String {
        String(format: localized(key, locale: locale), locale: locale, argument)
    }
}
