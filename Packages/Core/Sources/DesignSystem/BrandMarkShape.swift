import SwiftUI

/// Uygulama simgesinin bir parçası, vektör şekil olarak (`onsarj-icon-color.svg`).
///
/// Her parça simgenin görünüm kutusunun tamamına göre yerleştirilir: üç parça aynı çerçevede üst üste çizilince
/// simge oluşur. Görünüm kutusu verilen alana en-boy oranı korunarak ortalanır. Görsel yerine şekil kullanılır, çünkü
/// açılış efektinde şimşek ekranın çok üstüne büyür; şekil her boyutta keskin çizilir. Simgenin tamamı renkleriyle:
///
/// ```swift
/// BrandMarkShape.icon.frame(width: 120, height: 120)
/// ```
public struct BrandMarkShape: Shape {
    public enum Part: Sendable {
        /// Soldaki yarım halka.
        case arc
        /// Sağdaki yeşil parçalar.
        case segments
        /// Ortadaki şimşek.
        case bolt
    }

    private let part: Part

    public init(_ part: Part) {
        self.part = part
    }

    public func path(in rect: CGRect) -> Path {
        let box = BrandMarkGeometry.viewBox
        let scale = min(rect.width / box.width, rect.height / box.height)
        let origin = CGPoint(x: rect.midX - box.width * scale / 2, y: rect.midY - box.height * scale / 2)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + x * scale, y: origin.y + y * scale)
        }

        var path = Path()
        for segment in segments {
            switch segment {
            case .move(let x, let y):
                path.move(to: point(x, y))
            case .line(let x, let y):
                path.addLine(to: point(x, y))
            case .curve(let x1, let y1, let x2, let y2, let x, let y):
                path.addCurve(to: point(x, y), control1: point(x1, y1), control2: point(x2, y2))
            case .close:
                path.closeSubpath()
            }
        }
        return path
    }

    private var segments: [BrandMarkGeometry.PathSegment] {
        switch part {
        case .arc: BrandMarkGeometry.arc
        case .segments: BrandMarkGeometry.segments
        case .bolt: BrandMarkGeometry.bolt
        }
    }
}

extension BrandMarkShape {
    /// Simgenin tamamı, kendi renkleriyle (`Theme.brandMarkInk`, yeşil geçiş). Kare bir çerçeve verilir.
    public static var icon: some View {
        ZStack {
            BrandMarkShape(.arc).fill(Theme.brandMarkInk, style: FillStyle(eoFill: true))
            BrandMarkShape(.segments).fill(greenGradient, style: FillStyle(eoFill: true))
            BrandMarkShape(.bolt).fill(Theme.brandMarkInk)
        }
    }

    /// Yeşil parçaların renk geçişi; noktalar SVG'deki gibi, görünüm kutusuna göre.
    public static var greenGradient: LinearGradient {
        let box = BrandMarkGeometry.viewBox
        let start = BrandMarkGeometry.greenGradientStart
        let end = BrandMarkGeometry.greenGradientEnd
        return LinearGradient(
            colors: [Theme.brandMarkGreenTop, Theme.brandMarkGreenBottom],
            startPoint: UnitPoint(x: start.x / box.width, y: start.y / box.height),
            endPoint: UnitPoint(x: end.x / box.width, y: end.y / box.height)
        )
    }
}
