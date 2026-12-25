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
        case .charging: .charger
        case .saved: .saved
        case .settings: .settings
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

/// Menü sayfasının navigasyon ekranına ulaştığı yol: sayfayı kapatmak, bir yeri navigasyonun yer kartında göstermek
/// ("Uğra") ve bir yer türünü haritada aramak.
@MainActor
public struct NavigationMenuContext {
    private let model: NavigationScreenModel
    private let onDismiss: () -> Void
    private let onCategory: (PlaceCategory) -> Void

    init(
        model: NavigationScreenModel,
        onDismiss: @escaping () -> Void,
        onCategory: @escaping (PlaceCategory) -> Void
    ) {
        self.model = model
        self.onDismiss = onDismiss
        self.onCategory = onCategory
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

    /// Sayfayı kapatır ve yer türünü haritada, rotaya göre arar.
    public func searchCategory(_ category: PlaceCategory) {
        onCategory(category)
    }
}
