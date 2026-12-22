import DesignSystem
import Localization
import OnsarjCore
import SwiftUI

/// Navigasyonun "Şarj" sayfası: kalan şarj durakları, rotadaki sırayla. Her satırda ağ ve istasyon adı, tahmini varış
/// saati, varıştaki batarya, şarj süresi ve gücü. Satıra dokununca sayfa kapanır ve harita durağa odaklanır. Kalan
/// şarj durağı yoksa bunu söyleyen tek satır görünür.
struct ChargeStopsPage: View {
    let items: [ChargeStopItem]
    let onSelect: (ChargeStopItem) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ModalHeader(
                Text("navigation.charging.title", bundle: .onsarj),
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose)
            ScrollView {
                if items.isEmpty {
                    Text("navigation.charging.empty", bundle: .onsarj)
                        .font(Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Spacing.screenMargin)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            row(item)
                            if item.id != items.last?.id { InsetDivider() }
                        }
                    }
                }
            }
        }
        .background(Theme.backgroundSheet)
        .accessibilityIdentifier("navigation.charging")
    }

    private func row(_ item: ChargeStopItem) -> some View {
        Button {
            onSelect(item)
        } label: {
            HStack(alignment: .top, spacing: Spacing.md) {
                IconTile(.charger, tone: .green)
                texts(item)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.vertical, Spacing.md)
            .frame(minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("navigation.charging.focusHint", bundle: .onsarj))
        .accessibilityIdentifier("navigation.charging.stop")
    }

    private func texts(_ item: ChargeStopItem) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if item.isNext {
                Text("navigation.charging.next", bundle: .onsarj)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Text(verbatim: item.title)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
            if let subtitle = item.subtitle {
                Text(verbatim: subtitle)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            if let summary = Self.summary(of: item) {
                Text(verbatim: summary)
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    /// "Varış 14:20 · %23 · 25 dk. şarj · 120 kW"; bilinmeyen parçalar ve sıfır şarj süresi atlanır.
    static func summary(of item: ChargeStopItem, locale: Locale = .current) -> String? {
        let parts = [
            item.arrival.map { NavigationText.format("navigation.charging.arrival", NavigationText.clock($0)) },
            item.arrivalBatteryPercent.map { NavigationText.format("navigation.stop.battery.value", $0) },
            item.chargeMinutes.flatMap { $0 > 0 ? $0 : nil }
                .map {
                    NavigationText.format(
                        "navigation.charging.duration", TravelFormat.duration(minutes: $0, locale: locale))
                },
            item.chargerPowerKw.map { NavigationText.power(kilowatts: $0, locale: locale) },
        ]
        .compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
