import SwiftUI

/// Şarj ağının küçük logosu (istasyon detayının başlığı, aramadaki son arananlar): daire içinde logo. Ağın logosu
/// yoksa ya da yüklenemezse haritadaki pin gibi şimşek çizilir. Logo iki temada beyaz dairede durur (`logoSurface`);
/// şimşek verilen zeminde. Yazı boyutuyla birlikte büyür. VoiceOver için
/// gizlidir; ağ adı başlıkta okunur.
public struct NetworkLogo: View {
    private let url: URL?
    private let background: Color
    @ScaledMetric(relativeTo: .title3) private var diameter = Spacing.xxl

    /// - Parameter background: Şimşekli dairenin zemini; gri yüzeyin üstünde (`backgroundCard`) sayfa zemini verilir.
    public init(url: URL?, background: Color = Theme.backgroundCard) {
        self.url = url
        self.background = background
    }

    public var body: some View {
        content
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let url {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit()
                        .padding(Spacing.xs)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Theme.logoSurface)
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(background)
    }
}
