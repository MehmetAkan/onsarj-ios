import DesignSystem
import NavigationEngine
import SwiftUI
import Testing
import UIKit

@testable import CarPlayFeature

/// Manevra kartının zemini token'dan gelir ve aracın temasına çözülür; manevra okunun açık ve koyu sürümü vardır.
@Suite("CarPlay: manevra kartı zemini")
@MainActor
struct CarPlayGuidanceBackgroundTests {
    @Test("Açık temada açık gri, koyu temada koyu gri; ikisi de opak ve token'dan")
    func backgroundResolvesFromToken() {
        let light = CarPlayGuidanceBackground.color(for: .light)
        let dark = CarPlayGuidanceBackground.color(for: .dark)
        #expect(Self.rgba(light) == Self.rgba(UIColor(Palette.gray100)))
        #expect(Self.rgba(dark) == Self.rgba(UIColor(Palette.ink2)))
        #expect(Self.rgba(light).alpha == 255)
        #expect(Self.rgba(dark).alpha == 255)
    }

    @Test("Tema belirsizse açık temanın rengi kullanılır")
    func unspecifiedStyleFallsBackToLight() {
        #expect(
            Self.rgba(CarPlayGuidanceBackground.color(for: .unspecified))
                == Self.rgba(CarPlayGuidanceBackground.color(for: .light)))
    }

    @Test("Manevra okunun açık zemin ve koyu zemin için iki ayrı sürümü var")
    func maneuverSymbolHasLightAndDarkVariants() throws {
        let image = CarPlayButtonImage.make(NavigationManeuver.Kind.left.icon, scale: 2, font: Typography.display)
        let asset = try #require(image.imageAsset)
        let light = asset.image(with: UITraitCollection(userInterfaceStyle: .light))
        let dark = asset.image(with: UITraitCollection(userInterfaceStyle: .dark))
        #expect(light !== dark)
        #expect(light.pngData() != dark.pngData())
    }

    private struct RGBA: Equatable {
        let red: Int, green: Int, blue: Int, alpha: Int
    }

    /// Bileşenler 0–255 tamsayıya yuvarlanır; renk uzayı dönüşümündeki küçük kayma karşılaştırmayı bozmaz.
    private static func rgba(_ color: UIColor) -> RGBA {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGBA(
            red: Int((red * 255).rounded()), green: Int((green * 255).rounded()),
            blue: Int((blue * 255).rounded()), alpha: Int((alpha * 255).rounded()))
    }
}
