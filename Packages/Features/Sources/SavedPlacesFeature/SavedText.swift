import DesignSystem
import Foundation
import Localization
import OnsarjCore
import OnsarjDomain

/// "Kaydedilenler" ekranının metinleri.
enum SavedText {
    static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: localized(key), locale: .current, arguments: arguments)
    }

    /// Plan kartındaki bir değer: simgesi ve metni.
    struct Metric: Hashable {
        let icon: AppIcon
        let text: String
    }

    /// Kartın değerleri, sırayla süre, mesafe ve şarj durağı; bilinmeyen değer atlanır.
    static func metrics(of plan: some PlanCardContent, locale: Locale = .current) -> [Metric] {
        var metrics: [Metric] = []
        if let minutes = plan.totalDurationMinutes {
            metrics.append(Metric(icon: .planDriving, text: TravelFormat.duration(minutes: minutes, locale: locale)))
        }
        if let km = plan.distanceKm {
            metrics.append(Metric(icon: .planDistance, text: TravelFormat.distance(km: km, locale: locale)))
        }
        if let stops = plan.chargeStopCount {
            metrics.append(Metric(icon: .planChargeStops, text: format("saved.plans.chargeStops", stops)))
        }
        return metrics
    }

    /// Kartın tarih satırı: `key` anahtarlı metin ("Kaydedildi: 7 Ara 2026", "Planlandı: 7 Ara 2026").
    static func date(of plan: some PlanCardContent, key: String, locale: Locale = .current) -> String {
        let date = plan.createdAt.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
        return format(key, date)
    }

    /// Başlangıcın adı; adsız başlangıç "Benim konumum"dur (plan sonucundaki ad önerisiyle aynı).
    static func originName(of plan: some PlanCardContent) -> String {
        plan.origin.name ?? localized("routePlanning.currentLocation")
    }

    /// Hedefin adı; adsızsa "Kayıtlı konum".
    static func destinationName(of plan: some PlanCardContent) -> String {
        plan.destination.name ?? localized("saved.plans.unnamedPoint")
    }
}

extension SavedText {
    /// Kartta görünen ad: ev ve işte türün adı, diğerlerinde kayıt adı.
    static func name(of place: SavedPlace) -> String {
        switch place.kind {
        case .home: localized("saved.places.home")
        case .work: localized("saved.places.work")
        case .other: place.name
        }
    }

    /// Adın altındaki satır: ev ve işte kayıt adı (aramada seçilen yerin adı), diğerlerinde adres.
    static func detail(of place: SavedPlace) -> String? {
        switch place.kind {
        case .home, .work: place.name
        case .other: place.address
        }
    }

    static func icon(of kind: SavedPlace.Kind) -> AppIcon {
        switch kind {
        case .home: .home
        case .work: .work
        case .other: .place
        }
    }
}
