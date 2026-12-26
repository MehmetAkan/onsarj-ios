import DesignSystem
import SwiftUI

/// Konum sayfasının telefon ekranı: sade bir harita, ortada kullanıcının konumu, çevresinde şarj istasyonu pinleri.
///
/// Gerçek harita görüntüsü değildir: yer adı, işletme ve harita verisi taşımaz, kendi token'larımızla çizilir ve
/// temayla birlikte değişir. Ölçüler `PrimerPhoneMetrics.referenceWidth` genişliğindeki ekrana göredir (pt).
struct PrimerMapScreen: View {
    private enum Metrics {
        static let majorRoadWidth: CGFloat = 14
        static let minorRoadWidth: CGFloat = 7
        static let userDotDiameter: CGFloat = 16
        static let userDotBorder: CGFloat = 3
        static let userHaloDiameter: CGFloat = 56
        static let userHaloOpacity: Double = 0.16
        static let pinDiameter: CGFloat = 30
        static let pinBorder: CGFloat = 2
        static let pinBoltSize: CGFloat = 17
        static let pinStemWidth: CGFloat = 8
        static let pinDotDiameter: CGFloat = 7
        static let pinDotBorder: CGFloat = 1.5
        static let pinHaloDiameter: CGFloat = 15
        static let pinHaloOpacity: Double = 0.28
        static let pinShadowRadius: CGFloat = 2
    }

    /// Haritadaki bir istasyon: müsaitlik noktasının yeri ve rengi.
    private struct Pin {
        let point: CGPoint
        let availability: Color
    }

    private let water: [CGPoint] = [
        CGPoint(x: 0, y: 300), CGPoint(x: 50, y: 296), CGPoint(x: 90, y: 320),
        CGPoint(x: 108, y: 362), CGPoint(x: 112, y: 640), CGPoint(x: 0, y: 640),
    ]

    private let park: [CGPoint] = [
        CGPoint(x: 172, y: 104), CGPoint(x: 228, y: 98), CGPoint(x: 232, y: 156), CGPoint(x: 174, y: 160),
    ]

    private let majorRoads: [[CGPoint]] = [
        [CGPoint(x: -20, y: 200), CGPoint(x: 140, y: 172), CGPoint(x: 320, y: 192)],
        [CGPoint(x: 126, y: -20), CGPoint(x: 150, y: 172), CGPoint(x: 178, y: 640)],
    ]

    private let minorRoads: [[CGPoint]] = [
        [CGPoint(x: -20, y: 92), CGPoint(x: 320, y: 78)],
        [CGPoint(x: 56, y: -20), CGPoint(x: 70, y: 196), CGPoint(x: 62, y: 292)],
        [CGPoint(x: 246, y: -20), CGPoint(x: 252, y: 640)],
        [CGPoint(x: -20, y: 272), CGPoint(x: 152, y: 252)],
        [CGPoint(x: 162, y: 300), CGPoint(x: 320, y: 322)],
        [CGPoint(x: 96, y: 186), CGPoint(x: 104, y: 306)],
        [CGPoint(x: 120, y: 420), CGPoint(x: 320, y: 440)],
    ]

    private let user = CGPoint(x: 157, y: 236)

    private var pins: [Pin] {
        [
            Pin(point: CGPoint(x: 38, y: 150), availability: Theme.availabilityAvailable),
            Pin(point: CGPoint(x: 280, y: 140), availability: Theme.availabilityPartial),
            Pin(point: CGPoint(x: 214, y: 262), availability: Theme.availabilityAvailable),
            Pin(point: CGPoint(x: 136, y: 352), availability: Theme.availabilityAvailable),
        ]
    }

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.illustrationLand))
            context.fill(polygon(water), with: .color(Theme.illustrationWater))
            context.fill(polygon(park), with: .color(Theme.illustrationPark))
            stroke(minorRoads, width: Metrics.minorRoadWidth, in: &context)
            stroke(majorRoads, width: Metrics.majorRoadWidth, in: &context)
            drawUser(in: &context)
            for pin in pins {
                drawPin(pin, in: &context)
            }
        }
    }

    private func polygon(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }

    private func stroke(_ roads: [[CGPoint]], width: CGFloat, in context: inout GraphicsContext) {
        for road in roads {
            var path = Path()
            path.addLines(road)
            context.stroke(
                path, with: .color(Theme.illustrationRoad),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    private func drawUser(in context: inout GraphicsContext) {
        let color = Theme.illustrationUserLocation
        context.fill(
            circle(at: user, diameter: Metrics.userHaloDiameter), with: .color(color.opacity(Metrics.userHaloOpacity)))
        context.fill(
            circle(at: user, diameter: Metrics.userDotDiameter + Metrics.userDotBorder * 2),
            with: .color(Theme.onIllustrationUserLocation))
        context.fill(circle(at: user, diameter: Metrics.userDotDiameter), with: .color(color))
    }

    /// Haritadaki logosuz istasyon pininin sade hali: yeşil daire içinde şimşek, sap ve müsaitlik noktası.
    private func drawPin(_ pin: Pin, in context: inout GraphicsContext) {
        let center = CGPoint(x: pin.point.x, y: pin.point.y - Metrics.pinDiameter)
        context.fill(
            circle(at: pin.point, diameter: Metrics.pinHaloDiameter),
            with: .color(pin.availability.opacity(Metrics.pinHaloOpacity)))
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: Theme.shadowFloating, radius: Metrics.pinShadowRadius))
            layer.fill(stem(from: center, to: pin.point), with: .color(Theme.mapPinGenericFill))
            layer.fill(circle(at: center, diameter: Metrics.pinDiameter), with: .color(Theme.mapPinSurface))
            layer.fill(
                circle(at: center, diameter: Metrics.pinDiameter - Metrics.pinBorder * 2),
                with: .color(Theme.mapPinGenericFill))
        }
        let bolt = CGRect(
            x: center.x - Metrics.pinBoltSize / 2, y: center.y - Metrics.pinBoltSize / 2,
            width: Metrics.pinBoltSize, height: Metrics.pinBoltSize)
        context.fill(BrandMarkShape(.bolt).path(in: bolt), with: .color(Theme.mapPinGenericIcon))
        context.fill(
            circle(at: pin.point, diameter: Metrics.pinDotDiameter + Metrics.pinDotBorder * 2),
            with: .color(Theme.mapPinSurface))
        context.fill(circle(at: pin.point, diameter: Metrics.pinDotDiameter), with: .color(pin.availability))
    }

    /// Daireden müsaitlik noktasına sivrilen sap.
    private func stem(from center: CGPoint, to tip: CGPoint) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: center.x - Metrics.pinStemWidth / 2, y: center.y))
        path.addLine(to: CGPoint(x: center.x + Metrics.pinStemWidth / 2, y: center.y))
        path.addLine(to: CGPoint(x: tip.x, y: tip.y - Metrics.pinDotDiameter / 2))
        path.closeSubpath()
        return path
    }

    private func circle(at center: CGPoint, diameter: CGFloat) -> Path {
        Path(
            ellipseIn: CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter)
        )
    }
}
