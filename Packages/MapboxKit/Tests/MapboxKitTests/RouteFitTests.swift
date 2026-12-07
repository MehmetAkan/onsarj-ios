import CoreLocation
import MapboxMaps
import OnsarjDomain
import Testing
import UIKit

@testable import MapEngine

@MainActor
@Suite("Rota sığdırma kamerası ve rota etiketi")
struct RouteFitTests {
    private static let size = CGSize(width: 440, height: 956)
    private static let padding = UIEdgeInsets(top: 138, left: 24, bottom: 476, right: 24)
    /// Antalya → Gaziantep: ekrandan geniş, alçak bir çizgi.
    private static let wideLine = [
        GeoCoordinate(latitude: 36.8849, longitude: 30.7046), GeoCoordinate(latitude: 36.0750, longitude: 32.8370),
        GeoCoordinate(latitude: 37.0662, longitude: 37.3833),
    ]

    /// Mapbox'ın 512 noktalık karo düzeninde, kameraya göre ekrandaki nokta.
    private func screenPoint(_ coordinate: GeoCoordinate, camera: CameraOptions) throws -> CGPoint {
        let center = try #require(camera.center)
        let zoom = try #require(camera.zoom)
        let world = 512 * pow(2, zoom)
        func project(_ latitude: Double, _ longitude: Double) -> (Double, Double) {
            let radians = latitude * .pi / 180
            return ((longitude + 180) / 360 * world, (1 - log(tan(radians) + 1 / cos(radians)) / .pi) / 2 * world)
        }
        let point = project(coordinate.latitude, coordinate.longitude)
        let middle = project(center.latitude, center.longitude)
        return CGPoint(
            x: Self.size.width / 2 + (point.0 - middle.0), y: Self.size.height / 2 + (point.1 - middle.1))
    }

    @Test("Geniş rota dolgulu alanın içine ve ortasına gelir")
    func wideRouteFitsPaddedArea() throws {
        let camera = try #require(
            MapView.Coordinator.camera(fitting: Self.wideLine, padding: Self.padding, size: Self.size))
        let points = try Self.wideLine.map { try screenPoint($0, camera: camera) }
        for point in points {
            #expect(point.x >= Self.padding.left - 0.5 && point.x <= Self.size.width - Self.padding.right + 0.5)
            #expect(point.y >= Self.padding.top - 0.5 && point.y <= Self.size.height - Self.padding.bottom + 0.5)
        }
        let top = points.map(\.y).min() ?? 0
        let bottom = points.map(\.y).max() ?? 0
        let paddedMiddle = (Self.padding.top + Self.size.height - Self.padding.bottom) / 2
        #expect(abs((top + bottom) / 2 - paddedMiddle) < 1)
    }

    @Test("Tek noktada yakınlaşma sokak düzeyini geçmez")
    func singlePointZoomIsCapped() throws {
        let camera = try #require(
            MapView.Coordinator.camera(fitting: [Self.wideLine[0]], padding: Self.padding, size: Self.size))
        #expect(camera.zoom.map { Double($0) } == MapCamera.followZoom)
    }

    @Test("Etiket çizginin uzunluğunun ortasındadır")
    func labelMidpoint() throws {
        let line = [GeoCoordinate(latitude: 0, longitude: 0), GeoCoordinate(latitude: 0, longitude: 2)]
        let midpoint = try #require(RouteLayer.midpoint(of: line))
        #expect(abs(midpoint.longitude - 1) < 0.0001)
        #expect(abs(midpoint.latitude) < 0.0001)
    }
}
