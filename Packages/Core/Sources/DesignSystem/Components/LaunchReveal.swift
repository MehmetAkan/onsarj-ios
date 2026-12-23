import SwiftUI

/// Uygulama sıfırdan açılırken oynayan kısa giriş efekti (~1,4 sn).
///
/// Akış: zemin sistemin açılış ekranıyla aynı tondadır (`Theme.backgroundPrimary`). Ortada uygulama simgesi
/// (`BrandMarkShape`, kendi renkleriyle) arkasında çok hafif bir yeşil parıltıyla büyüyerek belirir. Sonra parıltı,
/// yarım halka ve yeşil parçalar küçülüp kaybolur; yalnızca şimşek kalır. Ardından şimşek büyüyüp ekranı kaplar:
/// zemin, şimşek biçiminde bir pencereyle delinir ve alttaki uygulama bu pencereden görünür; şimşeğin rengi solar.
/// Pencere için şimşek seçildi: halka ortası boş bir şekil olduğundan büyürken ekranı kaplamaz. Pencerenin büyümeye
/// başladığı an `onReveal` ile bildirilir (ana sayfanın yerine oturması için), efekt bitince `onFinished` çağrılır.
///
/// Hareketi Azalt açıksa simge kısa bir süre yerinde görünür ve efektin tamamı sade bir solmayla kaybolur;
/// `onReveal`'a animasyon verilmez.
///
/// Efekt dokunuşları almaz ve erişilebilirlikten gizlidir; uygulama arkada yüklenmeye devam eder.
public struct LaunchReveal: View {
    private let onReveal: (Animation?) -> Void
    private let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.initial
    /// Şimşek (pencerenin rengi) görünür mü; pencere büyürken kendi eğrisiyle, daha hızlı solar.
    @State private var isBoltTinted = true

    /// - Parameters:
    ///   - onReveal: Uygulama görünmeye başladı; uygulamanın kendi geçişinde kullanacağı animasyonla (Hareketi
    ///     Azalt açıkken `nil`).
    ///   - onFinished: Efekt bitti; gösteren yer onu kaldırır.
    public init(onReveal: @escaping (Animation?) -> Void, onFinished: @escaping () -> Void) {
        self.onReveal = onReveal
        self.onFinished = onFinished
    }

    public var body: some View {
        GeometryReader { proxy in
            let metrics = Metrics(size: proxy.size)
            ZStack {
                cover(boltSide: boltSide(metrics), glowDiameter: metrics.glowDiameter)
                ring(side: metrics.markSide)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .opacity(phase == .faded ? 0 : 1)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task { await play() }
    }

    // MARK: - Katmanlar

    /// Zemin, parıltı ve şimşek. Pencere ile şimşeğin rengi aynı çerçevede çizilir, böylece büyürken tek bir şekil
    /// olarak hareket ederler. Pencere yalnızca şimşek simgeden ayrıldıktan sonra açılır; renk onun üstünde solar.
    private func cover(boltSide: CGFloat, glowDiameter: CGFloat) -> some View {
        Rectangle()
            .fill(Theme.backgroundPrimary)
            .overlay { glow(diameter: glowDiameter) }
            .overlay {
                ZStack {
                    BrandMarkShape(.bolt)
                        .opacity(isWindowOpen ? 1 : 0)
                        .blendMode(.destinationOut)
                    BrandMarkShape(.bolt)
                        .fill(Theme.brandMarkInk)
                        .opacity(phase != .initial && isBoltTinted ? 1 : 0)
                }
                .frame(width: boltSide, height: boltSide)
            }
            .compositingGroup()
    }

    private func glow(diameter: CGFloat) -> some View {
        Circle()
            .fill(Theme.launchGlow)
            .frame(width: diameter, height: diameter)
            .blur(radius: diameter * Motion.glowBlurRatio)
            .scaleEffect(glowScale)
            .opacity(phase == .glow ? 1 : 0)
    }

    /// Simgenin yarım halkası ve yeşil parçaları; şimşek ayrı çizilir, çünkü pencereye o dönüşür.
    private func ring(side: CGFloat) -> some View {
        ZStack {
            BrandMarkShape(.arc).fill(Theme.brandMarkInk, style: FillStyle(eoFill: true))
            BrandMarkShape(.segments).fill(BrandMarkShape.greenGradient, style: FillStyle(eoFill: true))
        }
        .frame(width: side, height: side)
        .scaleEffect(ringScale)
        .opacity(phase == .glow || phase == .still ? 1 : 0)
    }

    // MARK: - Aşamalara göre değerler

    /// Şimşeğin (ve penceresinin) çerçeve kenarı; şimşek simgenin çerçevesine göre yerleştiği için halkayla hizalıdır.
    private func boltSide(_ metrics: Metrics) -> CGFloat {
        switch phase {
        case .initial: metrics.markSide * Motion.appearScale
        case .glow, .still, .faded: metrics.markSide
        case .collapsed: metrics.markSide * Motion.collapsedScale
        case .revealed: metrics.coverSide
        }
    }

    /// Pencere açık mı (şimşek simgeden ayrıldı).
    private var isWindowOpen: Bool {
        phase == .collapsed || phase == .revealed
    }

    private var glowScale: CGFloat {
        switch phase {
        case .initial: Motion.appearScale
        case .glow, .still, .faded: 1
        case .collapsed, .revealed: Motion.collapsedScale / 2
        }
    }

    private var ringScale: CGFloat {
        switch phase {
        case .initial: Motion.appearScale
        case .glow, .still, .faded: 1
        case .collapsed, .revealed: Motion.collapsedScale
        }
    }

    // MARK: - Zamanlama

    private func play() async {
        if reduceMotion {
            await playReduced()
            return
        }
        withAnimation(.spring(response: Motion.appearDuration, dampingFraction: 0.8)) { phase = .glow }
        await wait(Motion.appearDuration + Motion.holdDuration)
        withAnimation(.easeIn(duration: Motion.collapseDuration)) { phase = .collapsed }
        await wait(Motion.collapseDuration)
        // Pencere yavaş başlayıp hızlanarak büyür; renk ondan önce solar, ana sayfa yumuşakça yerine oturur.
        onReveal(.easeOut(duration: Motion.revealDuration))
        withAnimation(.easeIn(duration: Motion.revealDuration)) { phase = .revealed }
        withAnimation(.easeOut(duration: Motion.tintFadeDuration)) { isBoltTinted = false }
        await wait(Motion.revealDuration)
        onFinished()
    }

    /// Hareketi Azalt: simge yerinde belirir, kısa durur, her şey birlikte solar.
    private func playReduced() async {
        withAnimation(.easeOut(duration: Motion.reducedFadeDuration)) { phase = .still }
        await wait(Motion.reducedFadeDuration + Motion.holdDuration)
        onReveal(nil)
        withAnimation(.easeOut(duration: Motion.reducedFadeDuration)) { phase = .faded }
        await wait(Motion.reducedFadeDuration)
        onFinished()
    }

    private func wait(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    private enum Phase {
        case initial, glow, collapsed, revealed
        /// Hareketi Azalt: simge görünür.
        case still
        /// Hareketi Azalt: efekt soldu.
        case faded
    }

    private enum Motion {
        static let appearDuration: Double = 0.35
        static let holdDuration: Double = 0.4
        static let collapseDuration: Double = 0.2
        static let revealDuration: Double = 0.5
        static let tintFadeDuration: Double = 0.15
        static let reducedFadeDuration: Double = 0.25
        /// Simgenin ve parıltının belirmeye başladığı ölçek.
        static let appearScale: CGFloat = 0.3
        /// Parıltı küçüldükten sonra şimşeğin ölçeği.
        static let collapsedScale: CGFloat = 0.6
        static let glowBlurRatio: CGFloat = 0.3
    }

    /// Ekran boyutuna göre ölçüler; sabit nokta değeri yerine kısa kenarın oranları.
    private struct Metrics {
        /// Simgenin (kare) çerçeve kenarı.
        let markSide: CGFloat
        let glowDiameter: CGFloat
        /// Şimşeğin ekranı tamamen kaplaması için gereken çerçeve kenarı. Şimşek simge çerçevesinin ~%57'si
        /// yüksekliğindedir ve merkezinden en yakın kenarı kendi yüksekliğinin ~%18,5'i kadardır; yani çerçeve
        /// kenarının ~%10'u. Yarım köşegeni örtmek için çerçeve köşegenin ~5 katı olmalı (pay: 6,5).
        let coverSide: CGFloat

        init(size: CGSize) {
            markSide = min(size.width, size.height) * 0.4
            glowDiameter = markSide * 1.1
            coverSide = (size.width * size.width + size.height * size.height).squareRoot() * 6.5
        }
    }
}

#Preview {
    ZStack {
        Theme.brandPrimary
        Text(verbatim: "Uygulama")
    }
    .overlay { LaunchReveal(onReveal: { _ in }, onFinished: {}) }
}
