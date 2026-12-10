import Foundation
import Localization
import OnsarjDomain

/// Hedefler'deki tahmini rotaların metinleri: seçili rotanın özeti ve alternatifin seçili rotaya göre farkı.
/// Süre ve mesafe tam dakika ve tam km'ye yuvarlanıp öyle çıkarılır; ekranda görülen değerlerin farkı tutar.
enum EstimateFormat {
    /// "4 sa. 52 dk. · 412 km"
    static func summary(of estimate: RouteEstimate, locale: Locale = .current) -> String {
        let duration = PlanFormat.duration(minutes: minutes(estimate), locale: locale)
        let distance = PlanFormat.distance(km: estimate.distanceKm, locale: locale)
        return String(
            localized: "routePlanning.estimate.summary \(duration) \(distance)", bundle: .onsarj, locale: locale)
    }

    /// Seçili rotaya göre fark: "+11 dk. · +12 km", daha kısa sürüyorsa "−4 dk. · +3 km".
    static func difference(of route: RouteEstimate, from selected: RouteEstimate, locale: Locale = .current) -> String {
        let duration = PlanFormat.delta(minutes: minutes(route) - minutes(selected), locale: locale)
        let distance = PlanFormat.delta(km: kilometers(route) - kilometers(selected), locale: locale)
        return String(
            localized: "routePlanning.estimate.difference \(duration) \(distance)", bundle: .onsarj, locale: locale)
    }

    /// VoiceOver: "Alternatif rota, +11 dk. · +12 km"
    static func alternativeLabel(_ difference: String, locale: Locale = .current) -> String {
        String(localized: "routePlanning.estimate.alternative \(difference)", bundle: .onsarj, locale: locale)
    }

    private static func minutes(_ estimate: RouteEstimate) -> Int {
        Int(estimate.durationMinutes.rounded())
    }

    private static func kilometers(_ estimate: RouteEstimate) -> Int {
        Int(estimate.distanceKm.rounded())
    }
}
