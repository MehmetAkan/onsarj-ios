import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Navigasyonda bataryayı soran kartların ortak parçası: büyük yüzde ve altında ana sayfadaki araç kartıyla aynı
/// çubuk (`PercentText`, `BatteryLevelSlider`); sürücü alıştığı hareketle ayarlar. "Duraktan ayrıldınız", şarj
/// durağı ve "Uğra" / "Buraya" kartlarında kullanılır.
struct BatteryPicker: View {
    let percent: Int
    /// Çubuktan yeni yüzde; aralık dışı değeri model sınıra çeker.
    let onSet: (Int) -> Void

    @Environment(\.locale) private var locale

    private var level: BatteryLevel {
        BatteryLevel(percent: percent)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(PercentText.emphasized(level.percent, locale: locale))
                .font(Typography.numericLarge)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityIdentifier("navigation.stop.battery")
            BatteryLevelSlider(
                percent: level.percent, fillColor: Self.color(of: level),
                accessibilityLabel: Text("navigation.stop.battery", bundle: .onsarj), onChange: onSet, onCommit: {})
        }
    }

    /// Çubuğun dolgusu: `BatteryLevel.band`'den; eşikler Domain'de.
    static func color(of level: BatteryLevel) -> Color {
        switch level.band {
        case .low: Theme.batteryLow
        case .medium: Theme.batteryMedium
        case .high: Theme.batteryHigh
        }
    }
}
