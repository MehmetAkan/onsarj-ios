import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Şarj ağları sayfasındaki satır: ad (kaçınılan istasyonda altında ağın adı) ve kaldır düğmesi.
///
/// Adı çözülemeyen ağ "Bilinmeyen ağ", istasyon "Bilinmeyen istasyon" olarak gösterilir ve kaldırılabilir.
struct NetworkRow: View {
    let name: String?
    /// Adın altındaki ikincil satır (kaçınılan istasyonun ağı).
    let detail: String?
    /// Ad çözülemediğinde görünen metin.
    let unknownName: String
    let onRemove: () -> Void

    /// Tercih edilen veya kaçınılan ağ.
    init(name: String?, onRemove: @escaping () -> Void) {
        self.name = name
        detail = nil
        unknownName = String(localized: "networks.unknown", bundle: .onsarj)
        self.onRemove = onRemove
    }

    /// Kalıcı kaçınılan istasyon.
    init(station: Station?, onRemove: @escaping () -> Void) {
        name = station?.name
        detail = station?.network?.name
        unknownName = String(localized: "networks.unknownStation", bundle: .onsarj)
        self.onRemove = onRemove
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(verbatim: name ?? unknownName)
                    .font(Typography.body)
                    .foregroundStyle(name == nil ? Theme.textSecondary : Theme.textPrimary)
                if let detail {
                    Text(verbatim: detail)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.md)
            removeButton
        }
        .padding(.leading, Spacing.lg)
        .padding(.trailing, Spacing.xs)
    }

    private var removeButton: some View {
        Button(action: onRemove) {
            AppIcon.remove
                .font(Typography.buttonSmall)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            Text(
                verbatim: PlanText.format(
                    String(localized: "networks.accessibility.remove", bundle: .onsarj), name ?? unknownName)))
    }
}
