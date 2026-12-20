import SwiftUI

/// Sayfa başlığının arkasındaki marka deseni: Onsarj simgesi (halka ve şimşek, `BrandAsset.mark`) seyrek ve açık
/// tonda dizilir, aşağı doğru solarak zemine karışır. Kayıt ve profil sayfalarının üstünde durur.
///
/// Desen `Canvas` ile tek seferde çizilir (görünüm ağacına simge başına öğe eklenmez); satırlar yarım adım kaydırılır.
/// Renk `Theme.backdropPattern`; erişilebilirlikten gizlidir. Arka plan olarak verilir:
///
/// ```swift
/// header.background(alignment: .top) { BrandPatternBackdrop() }
/// ```
public struct BrandPatternBackdrop: View {
    /// Simgelerin arası; simge bunun yarısı boyutundadır.
    private let step = Spacing.xxxl
    private static let markID = "brand-mark"

    public init() {}

    public var body: some View {
        Canvas { context, size in
            guard let mark = context.resolveSymbol(id: Self.markID) else { return }
            let side = step / 2
            var row = 0
            var y = -side / 2
            while y < size.height {
                var x = row.isMultiple(of: 2) ? -side / 2 : side / 2
                while x < size.width {
                    context.draw(mark, in: CGRect(x: x, y: y, width: side, height: side))
                    x += step
                }
                y += step / 2 + side / 2
                row += 1
            }
        } symbols: {
            BrandAsset.mark
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Theme.backdropPattern)
                .frame(width: step / 2, height: step / 2)
                .tag(Self.markID)
        }
        .mask {
            LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
/// Açık ve koyu temada, üstte desen, altta düz zemin.
struct BrandPatternBackdropPreviews: PreviewProvider {
    static var previews: some View {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            VStack {
                BrandPatternBackdrop()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(2, contentMode: .fit)
                Spacer()
            }
            .background(Theme.backgroundPrimary)
            .preferredColorScheme(scheme)
            .previewDisplayName(scheme == .light ? "açık" : "koyu")
        }
    }
}
#endif
