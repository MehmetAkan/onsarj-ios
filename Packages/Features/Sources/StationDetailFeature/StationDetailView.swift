import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI
import UIKit

/// Haritada bir pine dokununca açılan istasyon detay sayfası.
///
/// Yukarıdan aşağı: paylaş ve kapat düğmeleri, başlık (ağ ve istasyon adı; ağ bilinmiyorsa yalnızca istasyon adı),
/// özet satırı, "Yol tarifi al", bilgi kartı, soketler, fiyatlandırma, olanaklar, derecelendirme ve en altta kaynak
/// bilgisi. Backend'in vermediği bölüm (çalışma saatleri, fiyatlandırma, olanaklar, son başarılı şarj) çizilmez.
/// Başlık pinden bilinen özetle hemen görünür; detay yüklenirken geri kalanı iskelet olarak çizilir, yüklenemezse
/// hata ve "Tekrar dene" gösterilir.
///
/// Başlığın sağında favori düğmesi (iyimser; başarısızsa eski haline döner ve kırmızı bildirim). "Oyları göster" oylar
/// sayfasını aynı yerde açar (`StationRatingsPage`); sayfa üç farklı yerde (pin sayfası, liste yığını, plan yığını)
/// açıldığı için alt sayfa ev sahibinin yığınına değil detayın kendi içine itilir, böylece uygulama katmanı değişmez.
///
/// Sayfa kendi sunumunu yapmaz (CLAUDE.md 5.3 kural 1): kapatma ve yol tarifi kapanışlarla dışarı bildirilir.
/// Yakındaki istasyonlar listesinden itildiğinde solda geri düğmesi, sağda paylaş ve kapat durur.
/// Başka bir özelliğin yığınında itildiğinde (plan sonucundaki şarj durağı) de öyledir ve "Yol tarifi al" çizilmez:
/// sayfa zaten bir rotanın içinden açılmıştır (proje sahibinin kararı, R2).
public struct StationDetailView: View {
    @State private var model: StationDetailModel
    /// Adres kopyalanınca yeşil "Adres kopyalandı"; favori güncellenemezse kırmızı bildirim.
    @State private var toast: StatusToast?
    /// Oylar sayfası açık mı.
    @State private var isShowingRatings = false
    private let onBack: (() -> Void)?
    private let onClose: () -> Void
    private let onDirections: ((Station.ID) -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - station: Pinden bilinen özet; başlık bununla hemen çizilir.
    ///   - sources: Detay, favoriler ve oylar.
    ///   - onClose: Kapat (X) düğmesi.
    ///   - onDirections: "Yol tarifi al".
    public init(
        station: Station,
        sources: StationDetailSources,
        onClose: @escaping () -> Void,
        onDirections: @escaping (Station.ID) -> Void
    ) {
        self.init(
            model: StationDetailModel(station: station, sources: sources),
            onClose: onClose,
            onDirections: onDirections
        )
    }

    /// Başka bir özelliğin yığınında itilen detay: solda geri, sağda paylaş ve kapat; "Yol tarifi al" yok.
    ///
    /// - Parameters:
    ///   - station: Bilinen özet; başlık bununla hemen çizilir.
    ///   - sources: Detay, favoriler ve oylar.
    ///   - onBack: Geri düğmesi; ev sahibi yığından bu sayfayı çıkarır.
    ///   - onClose: Kapat (X) düğmesi; ev sahibinin modalını kapatır.
    public init(
        station: Station,
        sources: StationDetailSources,
        onBack: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.init(
            model: StationDetailModel(station: station, sources: sources),
            onBack: onBack,
            onClose: onClose,
            onDirections: nil
        )
    }

    /// Sistem panosuna yazar ve "Adres kopyalandı" bildirimini gösterir.
    private func copyAddress(_ text: String) {
        UIPasteboard.general.string = text
        toast = .success(StationDetailText.localized("stationDetail.addressCopied"))
    }

    private func toggleFavorite() {
        Task {
            do {
                try await model.toggleFavorite()
            } catch {
                toast = .error(StationDetailText.localized("stationDetail.favorite.failed"))
            }
        }
    }

    private func showRatings() {
        withAnimation(reduceMotion ? nil : .default) { isShowingRatings = true }
    }

    /// - Parameters:
    ///   - onBack: Verilirse solda geri düğmesi çıkar (listeden veya başka bir yığında itilen detay).
    ///   - onDirections: `nil` ise "Yol tarifi al" çizilmez.
    init(
        model: StationDetailModel,
        onBack: (() -> Void)? = nil,
        onClose: @escaping () -> Void = {},
        onDirections: ((Station.ID) -> Void)? = { _ in }
    ) {
        _model = State(initialValue: model)
        self.onBack = onBack
        self.onClose = onClose
        self.onDirections = onDirections
    }

    public var body: some View {
        ZStack {
            if isShowingRatings {
                StationRatingsPage(
                    model: StationRatingsModel(
                        stationID: model.station.id, myRating: model.myRating, sources: model.sources,
                        changes: model.ratingChanges),
                    onBack: { withAnimation(reduceMotion ? nil : .default) { isShowingRatings = false } },
                    onClose: onClose
                )
                .transition(reduceMotion ? .opacity : .move(edge: .trailing))
            } else {
                detailPage
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
            }
        }
    }

    private var detailPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                header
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
            if let onBack {
                FloatingMapButton(icon: .back, accessibilityLabel: "common.back", bundle: .onsarj, action: onBack)
                Spacer()
                shareButton
            } else {
                shareButton
                Spacer()
            }
            FloatingMapButton(icon: .close, accessibilityLabel: "common.close", bundle: .onsarj, action: onClose)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
    }

    private var shareButton: some View {
        ShareLink(item: model.shareText) { AppIcon.share.floatingMapButtonSurface() }
            .buttonStyle(.floatingMap)
            .accessibilityLabel(StationDetailText.localized("stationDetail.share"))
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(verbatim: model.station.network?.name ?? model.station.name)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if model.station.network != nil {
                    Text(verbatim: model.station.name)
                        .font(Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            FavoriteButton(
                isFavorite: model.isFavorite, isEnabled: model.detail != nil, action: toggleFavorite)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            sections(for: StationDetailPlaceholder.detail(for: model.station))
                .redacted(reason: .placeholder)
                .disabled(true)
                .accessibilityHidden(true)
        case .loaded(let detail):
            sections(for: detail)
        case .failed:
            failure
        }
    }

    private func sections(for detail: StationDetail) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            StationSummaryRow(detail: detail, locale: locale)
            if let onDirections {
                PrimaryButton("stationDetail.directions", icon: .directions, bundle: .onsarj) {
                    onDirections(model.station.id)
                }
            }
            if StationInfoCard.hasContent(detail) {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    StationInfoCard(detail: detail, now: context.date) { copyAddress($0) }
                }
            }
            if !detail.connectorGroups.isEmpty {
                ConnectorsSection(groups: detail.connectorGroups)
            }
            if let tariffs = detail.tariffs {
                TariffsSection(tariffs: tariffs)
            }
            if let amenities = detail.amenities, !amenities.isEmpty {
                AmenitiesSection(amenities: amenities, onShowReviews: showRatings)
                RatingSection(rating: model.rating, onShowReviews: nil)
            } else {
                RatingSection(rating: model.rating, onShowReviews: showRatings)
            }
            StationSourceFooter(detail: detail)
        }
    }

    private var failure: some View {
        VStack(spacing: Spacing.md) {
            Text(StationDetailText.localized("stationDetail.loadFailed"))
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button {
                Task { await model.load() }
            } label: {
                Text("common.retry", bundle: .onsarj)
                    .font(Typography.button)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(minHeight: Spacing.minTapTarget)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.xl)
    }
}
