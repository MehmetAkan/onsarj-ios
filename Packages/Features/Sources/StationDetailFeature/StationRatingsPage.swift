import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Oyları göster" ile açılan oylar sayfası: topluluk özeti ve 1–5 dağılımı, altında "Oyunuz" (beş yıldız ve
/// "Oyumu sil"). Yalnızca puan vardır, yorum yoktur.
///
/// Detayın içinde açılır; solda geri (detaya döner), sağda kapat (detayın sunulduğu sayfayı kapatır). Hiç oy yoksa
/// "Henüz oy yok" çıkar; yüklenemezse hata ve "Tekrar dene". Oy kaydedilince ve silinince yeşil, başarısızsa kırmızı
/// bildirim gösterilir.
struct StationRatingsPage: View {
    @State private var model: StationRatingsModel
    @State private var toast: StatusToast?
    private let onBack: () -> Void
    private let onClose: () -> Void

    init(model: StationRatingsModel, onBack: @escaping () -> Void, onClose: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onBack = onBack
        self.onClose = onClose
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                Text(StationDetailText.localized("stationRatings.title"))
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                content
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.bottom, Spacing.xl)
        }
        .safeAreaInset(edge: .top, spacing: 0) { topButtons }
        .background(Theme.backgroundSheet)
        .statusToast(
            toast,
            placement: .floatingButtons(leadingButton: true, trailingButton: true),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: { toast = nil }
        )
        .task { await model.load() }
    }

    private var topButtons: some View {
        HStack(spacing: Spacing.sm) {
            CircleIconButton(icon: .back, accessibilityLabel: Text("common.back", bundle: .onsarj), action: onBack)
            Spacer()
            CircleIconButton(icon: .close, accessibilityLabel: Text("common.close", bundle: .onsarj), action: onClose)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.sm)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.xl)
        case .failed:
            RetryMessage(
                Text(StationDetailText.localized("stationRatings.loadFailed")),
                retryTitle: Text("common.retry", bundle: .onsarj)
            ) {
                Task { await model.load() }
            }
            .padding(.top, Spacing.xl)
        case .loaded(let distribution):
            if let distribution {
                RatingOverview(distribution: distribution)
            } else {
                Text(StationDetailText.localized("stationRatings.empty"))
                    .font(Typography.body)
                    .foregroundStyle(Theme.textSecondary)
            }
            MyRatingPicker(
                myRating: model.myRating, isSaving: model.isSaving, onRate: rate, onRemove: removeRating)
        }
    }

    private func rate(_ score: Int) {
        Task {
            do {
                show(try await model.rate(score))
            } catch {
                toast = .error(StationDetailText.localized("stationRatings.saveFailed"))
            }
        }
    }

    private func removeRating() {
        Task {
            do {
                show(try await model.removeRating())
            } catch {
                toast = .error(StationDetailText.localized("stationRatings.removeFailed"))
            }
        }
    }

    private func show(_ outcome: StationRatingsModel.Outcome?) {
        switch outcome {
        case .saved: toast = .success(StationDetailText.localized("stationRatings.saved"))
        case .removed: toast = .success(StationDetailText.localized("stationRatings.removed"))
        case .cancelled, nil: break
        }
    }
}
