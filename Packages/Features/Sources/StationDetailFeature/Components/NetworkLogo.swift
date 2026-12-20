import DesignSystem
import OnsarjDomain
import SwiftUI

/// Detay başlığının solundaki küçük ağ logosu: gri daire içinde logo. Ağın logosu yoksa ya da yüklenemezse
/// haritadaki pin gibi şimşek çizilir. Yazı boyutuyla birlikte büyür. VoiceOver için gizlidir; ağ adı başlıkta okunur.
struct NetworkLogo: View {
    let url: URL?
    @ScaledMetric(relativeTo: .title3) private var diameter = Spacing.xxl

    var body: some View {
        content
            .padding(Spacing.xs)
            .frame(width: diameter, height: diameter)
            .background(Theme.backgroundCard, in: Circle())
            .clipShape(Circle())
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let url {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit()
                } else {
                    fallback
                }
            }
        } else {
            fallback
        }
    }

    private var fallback: some View {
        AppIcon.charger
            .font(Typography.buttonSmall)
            .foregroundStyle(Theme.textSecondary)
    }
}
