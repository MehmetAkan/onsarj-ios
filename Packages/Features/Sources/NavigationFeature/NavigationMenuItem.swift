import DesignSystem
import OnsarjDomain
import SwiftUI

/// Navigasyonun alt menüsündeki seçenekler. "Şarj" navigasyonun kendi şerididir (`ChargeStopsStrip`); diğerleri
/// navigasyonun üstünde açılan sayfalardır (`page`) ve görünümlerini uygulama katmanı verir (özellikler birbirini
/// import etmez, CLAUDE.md 5.3).
public enum NavigationMenuItem: String, CaseIterable, Identifiable, Sendable {
    case search
    case charging
    case saved
    case settings

    public var id: Self { self }

    var icon: AppIcon {
        switch self {
        case .search: .search
        case .charging: .chargerFilled
        case .saved: .savedSelected
        case .settings: .settingsFilled
        }
    }

    var labelKey: LocalizedStringKey {
        switch self {
        case .search: "navigation.menu.search"
        case .charging: "navigation.menu.charging"
        case .saved: "navigation.menu.saved"
        case .settings: "navigation.menu.settings"
        }
    }

    /// Seçeneğin açtığı sayfa; navigasyonun kendi şeridini açan seçenekte (`charging`) `nil`.
    public var page: NavigationMenuPage? {
        switch self {
        case .search: .search
        case .charging: nil
        case .saved: .saved
        case .settings: .settings
        }
    }

    /// UI testlerinin düğmeyi bulduğu kimlik.
    var accessibilityIdentifier: String {
        "navigation.menu.\(rawValue)"
    }
}

/// Alt menüden navigasyonun üstünde açılan sayfa; görünümünü uygulama katmanı verir.
public enum NavigationMenuPage: String, Identifiable, Sendable {
    case search
    case saved
    case settings

    public var id: Self { self }
}

/// Menü sayfasının navigasyon ekranına ulaştığı yol: sayfayı kapatmak ve bir yeri navigasyonun yer kartında göstermek
/// ("Uğra").
@MainActor
public struct NavigationMenuContext {
    private let model: NavigationScreenModel
    private let onDismiss: () -> Void

    init(model: NavigationScreenModel, onDismiss: @escaping () -> Void) {
        self.model = model
        self.onDismiss = onDismiss
    }

    /// Sayfayı kapatır.
    public func dismiss() {
        onDismiss()
    }

    /// Sayfayı kapatır ve yeri navigasyonun yer kartında gösterir.
    public func showPlace(_ point: RoutePoint) {
        onDismiss()
        model.showPlace(point)
    }
}
