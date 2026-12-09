import SwiftUI

/// Sayfa göstergesi: aktif sayfa uzun kapsül, diğerleri yuvarlak nokta.
///
/// Yerleşik `.indexViewStyle` bu biçimi vermediği için elle çizilir. Ekran okuyucudan
/// gizlidir; sayfalar arasında gezinme kaydırmalı alanın kendisinden yapılır.
///
/// Kullananlar: karşılama ekranının tanıtım sayfaları, plan sonucunun alternatifleri.
public struct PageIndicator: View {
    private let count: Int
    private let currentIndex: Int

    /// - Parameters:
    ///   - count: Sayfa sayısı.
    ///   - currentIndex: Görünen sayfanın sırası (0'dan).
    public init(count: Int, currentIndex: Int) {
        self.count = count
        self.currentIndex = currentIndex
    }

    /// Noktanın çapı; aktif kapsülün yüksekliği de budur.
    private static let dotDiameter: CGFloat = 8

    /// Aktif sayfayı gösteren kapsülün genişliği.
    private static let activeDotWidth: CGFloat = 24

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(0..<count, id: \.self) { index in
                let isActive = index == currentIndex
                Capsule()
                    .fill(isActive ? Theme.indicatorActive : Theme.indicatorInactive)
                    .frame(
                        width: isActive ? Self.activeDotWidth : Self.dotDiameter,
                        height: Self.dotDiameter
                    )
            }
        }
        .animation(.easeInOut, value: currentIndex)
        .accessibilityHidden(true)
    }
}
