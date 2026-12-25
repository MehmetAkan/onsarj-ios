#if DEBUG
import CarPlay
import CarPlayFeature
import LocationKit
import DesignSystem
import SwiftUI

/// Araç ekranının geliştirme önizlemesi; yalnızca Debug derlemesinde vardır (`DebugFixtures` Release'den çıkarılır).
///
/// Xcode 27 simülatöründe CarPlay penceresi açılamıyor; araç ekranı yetki gelene kadar burada denenir. Harita ve
/// düğme davranışları gerçek koddur (`CarPlayMapScreen`); düğmelerin, listelerin ve manevra kartının çizimi Apple'a
/// aittir ve burada yalnızca taklit edilir, araçta farklı görünebilir. Açmak için başlatma argümanı:
/// `-onsarjCarPlayPreview YES`. Bu sayfa geliştiriciye yöneliktir; metinleri String Catalog'a girmez.
struct CarPlayPreview: View {
    /// Önizleme bu açılışta istendi mi.
    static var isRequested: Bool {
        UserDefaults.standard.bool(forKey: "onsarjCarPlayPreview")
    }

    @State private var screen: CarPlayMapScreen
    @State private var carScheme: ColorScheme = .light
    @State private var display: CarDisplay = .standard
    @State private var isPanning = false

    init(dependencies: AppDependencies) {
        _screen = State(
            initialValue: CarPlayMapScreen(
                stationRepository: dependencies.stationRepository,
                locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
                initialRegion: dependencies.initialMapRegion
            ))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(verbatim: "Araç ekranı önizlemesi")
                .font(Typography.title)
            Picker(selection: $carScheme) {
                Text(verbatim: "Açık").tag(ColorScheme.light)
                Text(verbatim: "Koyu").tag(ColorScheme.dark)
            } label: {
                Text(verbatim: "Araç teması")
            }
            .pickerStyle(.segmented)
            Picker(selection: $display) {
                ForEach(CarDisplay.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
            } label: {
                Text(verbatim: "Ekran")
            }
            .pickerStyle(.segmented)
            carScreen
            Text(
                verbatim: """
                    Harita, istasyonlar ve düğmelerin davranışı gerçek koddur. Düğmelerin, listelerin ve manevra \
                    kartının çizimi Apple'ın araç ekranını taklit eder; araçta farklı görünebilir.
                    """
            )
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 0)
        }
        .padding(Spacing.screenMargin)
        .background(Theme.backgroundPrimary)
    }

    /// Araç ekranı: haritanın üstünde Apple'ın harita düğmelerinin taklidi.
    private var carScreen: some View {
        ZStack(alignment: .bottomTrailing) {
            screen.mapView
            if isPanning {
                PanArrows { screen.pan($0) }
                    .padding(.trailing, Spacing.minTapTarget + Spacing.md)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                ImitatedBarButton(title: "Bitti") { isPanning = false }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(Spacing.sm)
            }
            VStack(spacing: Spacing.xs) {
                ForEach(isPanning ? CarPlayMapButton.panningButtons : CarPlayMapButton.allCases, id: \.self) { button in
                    ImitatedMapButton(icon: button.icon) {
                        screen.perform(button) { isPanning = true }
                    }
                }
            }
            .padding(Spacing.sm)
        }
        .environment(\.colorScheme, carScheme)
        .aspectRatio(display.aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
    }
}

/// CarPlay Simulator'ın hazır ekran boyutları (CarPlay Developer Guide, "Test your navigation app").
private enum CarDisplay: CaseIterable {
    /// 800 × 480 piksel, 2x.
    case standard
    /// 1920 × 720 piksel, 3x.
    case widescreen

    var title: String {
        switch self {
        case .standard: "Standart 800×480"
        case .widescreen: "Geniş 1920×720"
        }
    }

    var aspectRatio: CGFloat {
        switch self {
        case .standard: 800 / 480
        case .widescreen: 1920 / 720
        }
    }
}

/// `CPMapButton` taklidi.
private struct ImitatedMapButton: View {
    let icon: AppIcon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            icon
                .font(Typography.button)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.button))
        }
        .buttonStyle(.plain)
    }
}

/// Gezinme çubuğu düğmesinin (`CPBarButton`) taklidi.
private struct ImitatedBarButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(Typography.buttonSmall)
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, Spacing.md)
                .frame(minHeight: Spacing.minTapTarget)
                .background(Theme.backgroundElevated, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Kaydırma kipinde sistemin gösterdiği dört yön okunun taklidi.
private struct PanArrows: View {
    let onPan: (CPMapTemplate.PanDirection) -> Void

    var body: some View {
        ZStack {
            arrow(.up, angle: -90).frame(maxHeight: .infinity, alignment: .top)
            arrow(.down, angle: 90).frame(maxHeight: .infinity, alignment: .bottom)
            arrow(.left, angle: 180).frame(maxWidth: .infinity, alignment: .leading)
            arrow(.right, angle: 0).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(Spacing.sm)
    }

    private func arrow(_ direction: CPMapTemplate.PanDirection, angle: Double) -> some View {
        ImitatedMapButton(icon: .disclosure) { onPan(direction) }
            .rotationEffect(.degrees(angle))
    }
}
#endif
