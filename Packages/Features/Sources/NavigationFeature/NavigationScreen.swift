import DesignSystem
import Localization
import NavigationEngine
import SwiftUI

/// Tam ekran navigasyon: haritanın üstünde manevra bandı, altta varış saati ve kalan yol; durakta ve hedefte eylem
/// kartı. Rota hesaplanırken bekleme, alınamazsa sebebi ve "Tekrar dene". Yönlendirme sürerken haritaya dokununca
/// yakınlık ve konuma dönüş düğmeleri görünür (`NavigationMapControls`).
public struct NavigationScreen: View {
    @Bindable private var model: NavigationScreenModel
    /// Üst bandın ve alt şeridin yüksekliği; harita kamerası ve süsleri bunların arasında kalır.
    @State private var topHeight: CGFloat = 0
    @State private var bottomHeight: CGFloat = 0

    public init(model: NavigationScreenModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            NavigationMap(
                session: model.session, camera: model.camera, obscuredInsets: obscuredInsets,
                onInteraction: model.mapControls.reveal
            )
            .ignoresSafeArea()
            if showsMapControls {
                NavigationMapControls(camera: model.camera, visibility: model.mapControls)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            topContent
                .padding(.horizontal, Spacing.screenMargin)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { topHeight = $0 }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomContent
                .padding(.horizontal, Spacing.screenMargin)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { bottomHeight = $0 }
        }
        .task { await model.start() }
        .statusToast(
            model.toast, placement: .top, closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissToast
        )
        .alert(Text("navigation.end.title", bundle: .onsarj), isPresented: $model.confirmingEnd) {
            Button(role: .destructive) {
                Task { await model.end() }
            } label: {
                Text("navigation.end.confirm", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("navigation.end.keep", bundle: .onsarj)
            }
        }
    }

    /// Harita düğmeleri yalnızca rota varken; rota hesaplanırken ya da hata kartında anlamsızdır.
    private var showsMapControls: Bool {
        guard model.failure == nil else { return false }
        switch model.session.status.phase {
        case .guiding, .arrivedAtStop, .arrived: return true
        case .idle, .routing, .failed: return false
        }
    }

    /// Şeritlerin kapattığı alan ve aralarında bir boşluk.
    private var obscuredInsets: EdgeInsets {
        EdgeInsets(top: topHeight + Spacing.sm, leading: 0, bottom: bottomHeight + Spacing.sm, trailing: 0)
    }

    @ViewBuilder
    private var topContent: some View {
        if let maneuver = model.session.status.maneuver {
            ManeuverBanner(maneuver: maneuver)
        } else if model.session.status.phase == .routing {
            routingBanner
        }
    }

    @ViewBuilder
    private var bottomContent: some View {
        if let failure = model.failure {
            failureCard(failure)
        } else if let card = model.stopCard {
            StopActionCard(
                content: card, onPrimary: primaryAction, onSkip: { Task { await model.skipStop() } },
                onAdjustBattery: model.adjustBattery)
        } else if let proposal = model.proposal {
            ReplanProposalCard(
                plan: proposal, currentArrival: summary.arrival,
                onApply: { Task { await model.applyProposal() } }, onKeep: model.dismissProposal)
        } else {
            TripSummaryBar(
                summary: summary,
                onEnd: { model.confirmingEnd = true })
        }
    }

    private var summary: NavigationSummary {
        NavigationSummary(status: model.session.status, stops: model.stops, now: .now)
    }

    private var routingBanner: some View {
        HStack(spacing: Spacing.md) {
            ProgressView()
            Text("navigation.routing", bundle: .onsarj)
                .font(Typography.headline)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityIdentifier("navigation.routing")
    }

    private func failureCard(_ failure: NavigationFailure) -> some View {
        VStack(spacing: Spacing.md) {
            RetryMessage(
                Text(LocalizedStringKey(Self.failureKey(failure)), bundle: .onsarj),
                retryTitle: Text("navigation.retry", bundle: .onsarj)
            ) { Task { await model.retry() } }
            SecondaryButton("navigation.close", bundle: .onsarj) { model.close() }
                .accessibilityIdentifier("navigation.close")
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .accessibilityIdentifier("navigation.failure")
    }

    private func primaryAction() {
        Task {
            switch model.stopCard {
            case .arrivedAtCharger: await model.startCharging()
            case .charging: await model.finishCharging()
            case .arrivedAtDestination: await model.end()
            case nil: break
            }
        }
    }

    static func failureKey(_ failure: NavigationFailure) -> String {
        switch failure {
        case .noRoute: "navigation.failure.noRoute"
        case .offline: "navigation.failure.offline"
        case .unavailable: "navigation.failure.unavailable"
        }
    }
}
