import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Navigasyonun "Şarj" şeridi, alt şeritte: başlık ve X, kalan şarj duraklarının yana kaydırılan kartları (sonraki
/// kartın kenarı görünür, "Haritada plan" şeridiyle aynı davranış). Kartta yalnızca istasyon adı, tahmini varış,
/// varıştaki batarya ve birden çok durakta sıra ("2 / 5"); sürüşte dikkat dağıtmasın diye başka bilgi yoktur. Tek
/// durakta kaydırma ve sıra yoktur. Kaydırmak kartı seçer; harita seçili durağa odaklanır (`onSelect`).
struct ChargeStopsStrip: View {
    /// Sonraki kartın görünen kenarı için kartın şeritten dar kaldığı pay.
    private static let peek = Spacing.lg

    let browser: ChargeStopsBrowser
    let onSelect: (RoutePlanStop.ID) -> Void
    let onClose: () -> Void
    @State private var scrolledID: RoutePlanStop.ID?
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            header
                .padding(.horizontal, Spacing.lg)
            content
        }
        .padding(.vertical, Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.charging")
    }

    private var header: some View {
        HStack(spacing: Spacing.md) {
            Text("navigation.charging.title", bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            CircleIconButton(icon: .close, accessibilityLabel: Text("common.close", bundle: .onsarj), action: onClose)
                .accessibilityIdentifier("navigation.charging.close")
        }
    }

    @ViewBuilder
    private var content: some View {
        let items = browser.items
        if items.isEmpty {
            Text("navigation.charging.empty", bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, Spacing.lg)
        } else if items.count == 1, let item = items.first {
            card(item, position: nil)
                .padding(.horizontal, Spacing.lg)
        } else {
            cards(items)
        }
    }

    /// Kart şeridi. Konumu sayfanın kendi durumundadır (`scrolledID`) ve seçimle iki yönlü eşlenir.
    private func cards(_ items: [ChargeStopItem]) -> some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    card(item, position: (index + 1, items.count))
                        .containerRelativeFrame(.horizontal) { length, _ in length - Self.peek }
                        .id(item.id)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Spacing.lg, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $scrolledID, anchor: .leading)
        .onAppear { scrolledID = browser.selectedID }
        .onChange(of: scrolledID) { _, id in
            if let id, id != browser.selectedID { onSelect(id) }
        }
        .onChange(of: browser.selectedID) { _, id in
            guard id != scrolledID else { return }
            withAnimation(reduceMotion ? nil : .snappy) { scrolledID = id }
        }
    }

    private func card(_ item: ChargeStopItem, position: (Int, Int)?) -> some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            IconTile(.charger, tone: .green)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(verbatim: item.name)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                if let details = Self.details(of: item, locale: locale) {
                    Text(verbatim: details)
                        .font(Typography.numeric)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
            if let position {
                Text(verbatim: NavigationText.format("navigation.charging.position", position.0, position.1))
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.charging.stop")
    }

    /// "Varış 14:20 · %23"; bilinmeyen parçalar atlanır.
    static func details(of item: ChargeStopItem, locale: Locale = .current) -> String? {
        let parts = [
            item.arrival.map {
                NavigationText.format("navigation.charging.arrival", NavigationText.clock($0, locale: locale))
            },
            item.arrivalBatteryPercent.map { NavigationText.format("navigation.stop.battery.value", $0) },
        ]
        .compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
