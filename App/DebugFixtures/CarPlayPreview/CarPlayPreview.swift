#if DEBUG
import CarPlay
import CarPlayFeature
import LocationKit
import DesignSystem
import NavigationEngine
import NavigationFeature
import OnsarjCore
import SwiftUI

/// Araç ekranının geliştirme önizlemesi; yalnızca Debug derlemesinde vardır (`DebugFixtures` Release'den çıkarılır).
///
/// Telefon uygulamasının üstünde küçük, sürüklenebilir bir araç ekranı olarak durur: navigasyon telefonda olağan
/// yoldan başlatılır, araç ekranında aynı anda izlenir. Harita, düğme davranışları ve navigasyon gerçek koddur
/// (`CarPlayMapScreen`, tek navigasyon oturumu); düğmelerin, manevra kartının ve tahminlerin çizimi Apple'a aittir ve
/// burada yalnızca taklit edilir, araçta farklı görünebilir. Açmak için başlatma argümanı:
/// `-onsarjCarPlayPreview YES`. Durak uyarısı ve batarya listesi (`ImitatedStopAlert`), araçtan başlatma
/// (`ImitatedLaunchFlow`) da taklittir. Bu panel
/// geliştiriciye yöneliktir; metinleri String Catalog'a girmez.
struct CarPlayPreview: View {
    /// Önizleme bu açılışta istendi mi.
    static var isRequested: Bool {
        UserDefaults.standard.bool(forKey: "onsarjCarPlayPreview")
    }

    private let dependencies: AppDependencies
    private let panel: CarPlayPreviewWindow.PanelFrame
    @State private var screen: CarPlayMapScreen
    @State private var launch: CarPlayLaunchModel
    @State private var carScheme: ColorScheme = .light
    @State private var display: CarDisplay = .standard
    @State private var isPanning = false
    @State private var isCollapsed = false
    @State private var confirmingEnd = false
    @State private var offset: CGSize = .zero
    @GestureState private var dragOffset: CGSize = .zero

    init(dependencies: AppDependencies, panel: CarPlayPreviewWindow.PanelFrame) {
        self.dependencies = dependencies
        self.panel = panel
        _screen = State(
            initialValue: CarPlayMapScreen(
                navigation: dependencies.navigationSession,
                stationRepository: dependencies.stationRepository,
                locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
                initialRegion: dependencies.initialMapRegion
            ))
        _launch = State(initialValue: CarPlayLaunchModel(sources: .app(dependencies)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            header
            if !isCollapsed {
                carScreen
                Text(verbatim: "Çizimler Apple'ın araç ekranının taklidi; araçta farklı görünebilir.")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(Spacing.sm)
        .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.card))
        .shadow(color: Theme.shadowFloating, radius: Spacing.md)
        .containerRelativeFrame(.horizontal) { width, _ in width * Self.widthFraction }
        .offset(x: offset.width + dragOffset.width, y: offset.height + dragOffset.height)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: { [panel] in
            panel.rect = $0
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, Spacing.xxxl)
        .task { if !isNavigating { await launch.open() } }
        .onChange(of: isNavigating) { if isNavigating { launch.close() } }
        .confirmationDialog(Text(verbatim: "Navigasyon bitirilsin mi?"), isPresented: $confirmingEnd) {
            Button(role: .destructive) {
                Task { await dependencies.drive.screen?.end() }
            } label: {
                Text(verbatim: "Bitir")
            }
        }
    }

    /// Araçtaki gibi: navigasyon yokken açılış listesi açılır, navigasyon başlayınca kapanır.
    private var isNavigating: Bool {
        dependencies.navigationSession.request != nil
    }

    /// Panelin ekran genişliğine oranı.
    private static let widthFraction: CGFloat = 0.92

    /// Sürükleme tutamağı ve ayarlar: araç teması, ekran boyutu, küçültme.
    private var header: some View {
        HStack(spacing: Spacing.sm) {
            Text(verbatim: "Araç ekranı")
                .font(Typography.buttonSmall)
            Spacer(minLength: 0)
            headerButton(carScheme == .dark ? "Koyu" : "Açık") { carScheme = carScheme == .dark ? .light : .dark }
            headerButton(display.title) { display = display == .standard ? .widescreen : .standard }
            headerButton(isCollapsed ? "Aç" : "Küçült") { isCollapsed.toggle() }
        }
        .font(Typography.caption)
        .foregroundStyle(Theme.textPrimary)
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .updating($dragOffset) { value, state, _ in state = value.translation }
                .onEnded { value in
                    offset.width += value.translation.width
                    offset.height += value.translation.height
                })
    }

    private func headerButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .frame(minHeight: Spacing.minTapTarget)
        }
    }

    /// Araç ekranı: haritanın üstünde Apple'ın harita düğmelerinin, manevra kartının ve "Bitir"in taklidi.
    private var carScreen: some View {
        ZStack(alignment: .bottomTrailing) {
            screen.mapView
            navigationOverlay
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
            if !isNavigating, !isPanning, launch.phase == .closed {
                ImitatedBarButton(title: CarPlayLaunchText.title) { Task { await launch.open() } }
                    .accessibilityIdentifier("carplay.preview.launch.open")
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(Spacing.sm)
            }
        }
        .overlay { ImitatedLaunchFlow(model: launch) }
        .environment(\.colorScheme, carScheme)
        .aspectRatio(display.aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
    }

    /// Navigasyon sürerken sol üstte "Bitir" ve manevra kartı; karar bekleniyorsa altta durak uyarısı.
    @ViewBuilder
    private var navigationOverlay: some View {
        let session = dependencies.navigationSession
        if session.request != nil, !isPanning {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ImitatedBarButton(title: "Bitir") { confirmingEnd = true }
                ImitatedManeuverCard(status: session.status, remainingTime: dependencies.drive.screen?.remainingTime)
            }
            .padding(Spacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        if !isPanning, let decision = dependencies.drive.screen?.decision {
            ImitatedStopAlert(prompt: CarPlayStopPrompt(decision), actions: stopActions)
                .padding(Spacing.sm)
                .padding(.trailing, Spacing.minTapTarget + Spacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }

    private var stopActions: CarPlayStopActions {
        .phone(dependencies.drive)
    }
}

/// Manevra kartının (`CPManeuver`) ve yolculuk tahmininin taklidi.
private struct ImitatedManeuverCard: View {
    let status: NavigationStatus
    let remainingTime: TimeInterval?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            switch status.phase {
            case .routing:
                Text(verbatim: "Yükleniyor…")
            case .arrivedAtStop:
                Text(verbatim: "Durağa varıldı")
            default:
                if let maneuver = status.maneuver {
                    HStack(spacing: Spacing.sm) {
                        maneuver.kind.icon.font(Typography.headline)
                        Text(verbatim: TravelFormat.nearbyDistance(km: maneuver.distanceMeters / 1_000))
                            .font(Typography.numeric)
                    }
                    Text(verbatim: maneuver.text)
                        .lineLimit(2)
                }
                if let meters = status.distanceRemainingMeters,
                    let seconds = remainingTime ?? status.drivingTimeRemaining
                {
                    Text(verbatim: estimate(meters: meters, seconds: seconds))
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .font(Typography.caption)
        .foregroundStyle(Theme.textPrimary)
        .padding(Spacing.sm)
        .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.button))
        .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width / 2 }
    }

    private func estimate(meters: Double, seconds: TimeInterval) -> String {
        let arrival = Date().addingTimeInterval(seconds).formatted(date: .omitted, time: .shortened)
        let minutes = Int((seconds / 60).rounded(.up))
        return "\(arrival) · \(TravelFormat.duration(minutes: minutes)) · \(TravelFormat.distance(km: meters / 1_000))"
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
