import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI
import UIKit

/// Haritada bir pine dokununca açılan istasyon detay sayfası.
///
/// Üstte sabit başlık: küçük ağ logosu, ağ ve istasyon adı (ağ bilinmiyorsa yalnızca istasyon adı), sağda gri
/// yuvarlak paylaş ve kapat. Kayan içerik: özet satırı, bilgi kartı, soketler, fiyatlandırma, olanaklar,
/// derecelendirme ve en altta kaynak bilgisi. Altta sabit çubuk: "Yol tarifi al" ve yanında favori; üstündeki solma
/// ve açılışta bir kez görünen kaydırma çubuğu içeriğin aşağıda sürdüğünü gösterir (proje sahibinin isteği, Adım 87).
/// Backend'in vermediği bölüm (çalışma saatleri, fiyatlandırma, olanaklar, son başarılı şarj) çizilmez.
/// Başlık pinden bilinen özetle hemen görünür; detay yüklenirken geri kalanı iskelet olarak çizilir, yüklenemezse
/// hata ve "Tekrar dene" gösterilir.
///
/// Favori düğmesi nötr renkte ve iyimserdir (başarısızsa eski haline döner ve kırmızı bildirim). "Oyları göster" oylar
/// sayfasını aynı yerde açar (`StationRatingsPage`); sayfa üç farklı yerde (pin sayfası, liste yığını, plan yığını)
/// açıldığı için alt sayfa ev sahibinin yığınına değil detayın kendi içine itilir, böylece uygulama katmanı değişmez.
///
/// Sayfa kendi sunumunu yapmaz (CLAUDE.md 5.3 kural 1): kapatma ve yol tarifi kapanışlarla dışarı bildirilir.
/// Yakındaki istasyonlar listesinden itildiğinde üstte solda geri düğmesi, sağda paylaş ve kapat, altında başlık
/// durur.
/// Başka bir özelliğin yığınında itildiğinde (plan sonucundaki şarj durağı) de öyledir; "Yol tarifi al" ve alt çubuk
/// çizilmez, favori üstte paylaşın yanına geçer: sayfa zaten bir rotanın içinden açılmıştır (proje sahibinin kararı,
/// R2).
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
            content
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.top, Spacing.xs)
                .padding(.bottom, Spacing.xl)
        }
        .scrollIndicatorsFlash(onAppear: true)
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .background(Theme.backgroundSheet)
        .statusToast(
            toast,
            placement: .floatingButtons(leadingButton: true, trailingButton: true),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: { toast = nil }
        )
        .task { await model.load() }
    }

    /// Sabit üst bölüm. Pin detayında tek satır: logo, başlık, paylaş ve kapat. Başka bir yığında itilen detayda
    /// üstte geri ve sağda düğmeler, altında logo ve başlık; "Yol tarifi al" yoksa favori de buradadır.
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if let onBack {
                HStack(spacing: Spacing.sm) {
                    CircleIconButton(
                        icon: .back, accessibilityLabel: Text("common.back", bundle: .onsarj), action: onBack)
                    Spacer(minLength: Spacing.sm)
                    if onDirections == nil {
                        favoriteButton(size: .regular)
                    }
                    shareButton
                    closeButton
                }
                title
            } else {
                HStack(alignment: .top, spacing: Spacing.sm) {
                    title
                    shareButton
                    closeButton
                }
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.md)
        .background(Theme.backgroundSheet)
    }

    /// Küçük ağ logosu, ağ adı ve istasyon adı; ağ bilinmiyorsa yalnızca istasyon adı.
    private var title: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            NetworkLogo(url: model.station.network?.logoURL)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: model.station.network?.name ?? model.station.name)
                    .font(Typography.sectionTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                if model.station.network != nil {
                    Text(verbatim: model.station.name)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
    }

    private var shareButton: some View {
        ShareLink(item: model.shareText) { AppIcon.share.circleIconButtonSurface() }
            .buttonStyle(.floatingMap)
            .accessibilityLabel(StationDetailText.localized("stationDetail.share"))
    }

    private var closeButton: some View {
        CircleIconButton(icon: .close, accessibilityLabel: Text("common.close", bundle: .onsarj), action: onClose)
    }

    private func favoriteButton(size: CircleIconButton.Size) -> some View {
        FavoriteButton(isFavorite: model.isFavorite, isEnabled: model.detail != nil, size: size, action: toggleFavorite)
    }

    /// Altta sabit çubuk: "Yol tarifi al" ve yanında favori. Üstündeki solma, içeriğin aşağıda sürdüğünü gösterir.
    /// Yol tarifi olmayan detayda (başka bir yığında itilen) çizilmez.
    @ViewBuilder private var bottomBar: some View {
        if let onDirections {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Theme.backgroundSheet.opacity(0), Theme.backgroundSheet],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: Spacing.xl)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                HStack(spacing: Spacing.sm) {
                    PrimaryButton("stationDetail.directions", icon: .directions, bundle: .onsarj) {
                        onDirections(model.station.id)
                    }
                    favoriteButton(size: .large)
                }
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.bottom, Spacing.sm)
                .background(Theme.backgroundSheet)
            }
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
