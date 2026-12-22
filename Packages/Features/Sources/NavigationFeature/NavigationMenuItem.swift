import DesignSystem
import OnsarjDomain
import SwiftUI

/// Navigasyonun alt menüsündeki seçenekler. Ekran yalnızca seçimi bildirir ve sayfayı navigasyonun üstünde açar;
/// sayfanın görünümünü uygulama katmanı verir (özellikler birbirini import etmez, CLAUDE.md 5.3).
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

    /// UI testlerinin düğmeyi bulduğu kimlik.
    var accessibilityIdentifier: String {
        "navigation.menu.\(rawValue)"
    }
}

/// Menü sayfasının navigasyon ekranına ulaştığı yol: sayfayı kapatmak, bir yeri navigasyonun yer kartında göstermek
/// ("Uğra") ve navigasyonun kendi sayfası olan kalan şarj durakları.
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

    /// "Şarj" sayfası: kalan şarj durakları; seçilen durak sayfa kapanınca haritada gösterilir.
    public var chargeStopsPage: some View {
        ChargeStopsPage(
            items: model.remainingChargeStops(),
            onSelect: { item in
                onDismiss()
                model.focusChargeStop(item)
            },
            onClose: onDismiss)
    }
}
