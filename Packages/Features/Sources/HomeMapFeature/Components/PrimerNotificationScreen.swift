import DesignSystem
import Localization
import SwiftUI

/// Bildirim sayfasının telefon ekranı: kilit ekranında üst üste iki onsarj bildirimi.
///
/// Saat ve tarih çizilmez; çizim günden bağımsızdır. Bildirim metni geneldir, bugün olmayan bir özelliği vaat etmez.
/// Ölçüler `PrimerPhoneMetrics.referenceWidth` genişliğindeki ekrana göredir (pt); yazılar bu ekranla birlikte
/// ölçeklenir.
struct PrimerNotificationScreen: View {
    private enum Metrics {
        /// İlk bildirimin ekranın üstünden uzaklığı.
        static let cardTop: CGFloat = 160
        /// Arkadaki bildirimin öndekinin altından görünen payı ve küçülmesi.
        static let stackOffset: CGFloat = 12
        static let stackScale: CGFloat = 0.92
        static let stackOpacity: Double = 0.7
        static let appIconSize: CGFloat = 38
        static let cardShadowRadius: CGFloat = 10
        static let cardShadowY: CGFloat = 4
    }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Theme.illustrationScreenTint, Theme.backgroundPrimary],
                startPoint: .top,
                endPoint: .bottom
            )
            card
                .background { cardShape }
                .background(alignment: .bottom) {
                    cardShape
                        .opacity(Metrics.stackOpacity)
                        .scaleEffect(Metrics.stackScale, anchor: .bottom)
                        .offset(y: Metrics.stackOffset)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Metrics.cardTop)
        }
        .dynamicTypeSize(.large)
    }

    private var card: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            appIcon
            VStack(alignment: .leading, spacing: Spacing.xs / 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text("permissions.primer.notifications.sampleApp", bundle: .onsarj)
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer(minLength: Spacing.sm)
                    Text("permissions.primer.notifications.sampleTime", bundle: .onsarj)
                        .font(Typography.captionSmall)
                        .foregroundStyle(Theme.textSecondary)
                }
                Text("permissions.primer.notifications.sampleTitle", bundle: .onsarj)
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("permissions.primer.notifications.sampleMessage", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondaryStrong)
            }
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.md)
    }

    private var cardShape: some View {
        RoundedRectangle(cornerRadius: Radius.sheet, style: .continuous)
            .fill(Theme.backgroundElevated)
            .shadow(color: Theme.shadowFloating, radius: Metrics.cardShadowRadius, y: Metrics.cardShadowY)
    }

    /// Uygulama simgesi: açık zemin üzerinde marka işareti.
    private var appIcon: some View {
        BrandMarkShape.icon
            .padding(Spacing.xs)
            .frame(width: Metrics.appIconSize, height: Metrics.appIconSize)
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
    }
}
