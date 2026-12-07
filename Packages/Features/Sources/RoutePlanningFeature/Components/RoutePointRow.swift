import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Hedefler listesindeki bir satır: solda sıralama tutamacı, türünün simgesi, ad (ve alt başlık), sağda
/// isteğe bağlı kaldır (X). Satıra dokununca nokta değiştirilir; tutamaç sürüklenince sıralanır.
///
/// Tutamaç VoiceOver'da ayarlanabilir öğedir: yukarı/aşağı kaydırma noktayı bir sıra taşır.
struct RoutePointRow: View {
    enum Role: Equatable {
        case start
        case stop
        case destination
    }

    let point: RoutePoint
    let role: Role
    /// Kullanıcının konumu biliniyor mu; "Benim konumum" satırının uyarısı buna bağlıdır.
    let isLocationAvailable: Bool
    let showsRemove: Bool
    let onTap: () -> Void
    let onRemove: () -> Void
    let onMoveUp: (() -> Void)?
    let onMoveDown: (() -> Void)?
    /// Tutamacın sürükleme hareketi.
    let handleGesture: AnyGesture<Void>

    /// Simge sütununun genişliği; yazı boyutuyla büyür.
    @ScaledMetric(relativeTo: .body) private var iconColumn = Spacing.xxl

    var body: some View {
        HStack(spacing: 0) {
            handle
            Button(action: onTap) {
                HStack(spacing: Spacing.md) {
                    icon.frame(width: iconColumn, height: iconColumn)
                    titles
                }
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(
                isWarning ? Text("routePlanning.locationUnavailable", bundle: .onsarj) : Text(verbatim: ""))
            if showsRemove {
                removeButton
            }
        }
        .padding(.trailing, showsRemove ? 0 : Spacing.lg)
    }

    // MARK: - Parçalar

    private var handle: some View {
        AppIcon.reorder
            .font(Typography.body)
            .foregroundStyle(Theme.textSecondary)
            .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
            .contentShape(Rectangle())
            .gesture(handleGesture)
            .accessibilityElement()
            .accessibilityLabel(Text("routePlanning.accessibility.reorder", bundle: .onsarj))
            .accessibilityHint(Text("routePlanning.accessibility.reorderHint", bundle: .onsarj))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onMoveDown?()
                case .decrement: onMoveUp?()
                @unknown default: break
                }
            }
    }

    @ViewBuilder private var icon: some View {
        if isWarning {
            AppIcon.warning
                .font(Typography.body)
                .foregroundStyle(Theme.textError)
        } else if role == .destination {
            AppIcon.routeDestination
                .font(Typography.body)
                .foregroundStyle(Theme.textPrimary)
        } else {
            switch point.kind {
            case .currentLocation:
                AppIcon.currentLocation
                    .font(Typography.body)
                    .foregroundStyle(Theme.textPrimary)
            case .place:
                AppIcon.routeStop
                    .font(Typography.body)
                    .foregroundStyle(Theme.textPrimary)
            case .station:
                AppIcon.charger
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.onActionPrimary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.actionPrimary, in: Circle())
            }
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 0) {
            name
                .font(Typography.body)
                .foregroundStyle(point.isCurrentLocation ? Theme.textSecondary : Theme.textPrimary)
            if let subtitle {
                subtitle
                    .font(Typography.caption)
                    .foregroundStyle(isWarning ? Theme.textError : Theme.textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var removeButton: some View {
        Button(action: onRemove) {
            AppIcon.remove
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: Spacing.minTapTarget + Spacing.sm, height: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("routePlanning.accessibility.remove", bundle: .onsarj))
    }

    // MARK: - Metin

    /// "Benim konumum" satırı konum bilinmezken uyarı taşır.
    private var isWarning: Bool {
        point.isCurrentLocation && !isLocationAvailable
    }

    private var name: Text {
        point.displayName.map { Text($0) } ?? Text("routePlanning.currentLocation", bundle: .onsarj)
    }

    private var subtitle: Text? {
        if isWarning { return Text("routePlanning.locationUnavailable", bundle: .onsarj) }
        return point.subtitle.map { Text($0) }
    }

    /// VoiceOver: rolü ve adı ("Hedef: Gaziantep").
    private var accessibilityLabel: Text {
        let name = point.displayName ?? String(localized: "routePlanning.currentLocation", bundle: .onsarj)
        return switch role {
        case .start: Text("routePlanning.accessibility.start \(name)", bundle: .onsarj)
        case .stop: Text("routePlanning.accessibility.stop \(name)", bundle: .onsarj)
        case .destination: Text("routePlanning.accessibility.destination \(name)", bundle: .onsarj)
        }
    }
}
