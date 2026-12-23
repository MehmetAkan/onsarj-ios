import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// Şarj durağındaki kart: varışta "Şarja başla" ve "Durağı atla", şarjda batarya ve "Şarj bitti". Hedefte
/// "Yolculuğu bitir". Şarjda batarya planın çıkış bataryasıyla gelir; sürücü ana sayfadaki çubukla düzeltir (yeni
/// plan bundan hesaplanır).
struct StopActionCard: View {
    enum Content {
        case arrivedAtCharger(name: String, chargeMinutes: Int?)
        case charging(name: String, batteryPercent: Int?)
        case arrivedAtDestination(name: String?)
    }

    let content: Content
    let onPrimary: () -> Void
    let onSkip: () -> Void
    /// Bataryayı çubuktan ayarla.
    let onSetBattery: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(title)
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
            if let detail {
                Text(detail)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            if case .charging(_, let percent?) = content {
                BatteryPicker(percent: percent, onSet: onSetBattery)
            }
            PrimaryButton(primaryKey, bundle: .onsarj, action: onPrimary)
                .accessibilityIdentifier("navigation.stop.primary")
            if case .arrivedAtCharger = content {
                SecondaryButton("navigation.stop.skip", bundle: .onsarj, action: onSkip)
                    .accessibilityIdentifier("navigation.stop.skip")
            }
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
    }

    private var title: String {
        switch content {
        case .arrivedAtCharger(let name, _): NavigationText.format("navigation.stop.arrived", name)
        case .charging(let name, _): NavigationText.format("navigation.stop.charging", name)
        case .arrivedAtDestination(let name):
            name.map { NavigationText.format("navigation.arrived.named", $0) }
                ?? NavigationText.localized("navigation.arrived")
        }
    }

    private var detail: String? {
        guard case .arrivedAtCharger(_, let minutes?) = content else { return nil }
        return NavigationText.format("navigation.stop.plannedCharge", TravelFormat.duration(minutes: minutes))
    }

    private var primaryKey: LocalizedStringKey {
        switch content {
        case .arrivedAtCharger: "navigation.stop.startCharging"
        case .charging: "navigation.stop.finishCharging"
        case .arrivedAtDestination: "navigation.finish"
        }
    }
}
