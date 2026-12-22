import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Haritada bir yere (hastane, müze, AVM…) dokununca açılan yer kartı.
///
/// Üstte sabit başlık: yerin adı ve sağda kapat; altta sabit "Yol tarifi al". Aradaki `details` bölümü yerin
/// ayrıntılarını (fotoğraf, puan, yorum) gösterir; onu sağlayan görünüm uygulama katmanından verilir, özellik onu
/// sağlayan servisi bilmez (CLAUDE.md 5.3 kural 2).
///
/// İki boy vardır:
/// - **Kısa** (`isExpanded == false`): kart içeriğinin boyundadır, yalnızca adı ve eylemi gösterir. Ayrıntılar
///   aranırken (`isLoadingDetails`) adın yanında küçük bir yükleniyor göstergesi döner.
/// - **Uzun** (`isExpanded == true`): ayrıntı bölümü başlıkla düğme arasında kalan alanı doldurur ve kendi içinde
///   kayar. Sayfayı büyütmek sunan katmanın işidir.
///
/// Kart kendi sunumunu yapmaz (CLAUDE.md 5.3 kural 1): kapatma ve yol tarifi kapanışlarla dışarı bildirilir.
public struct PlaceDetailView<Details: View>: View {
    private let point: RoutePoint
    private let details: Details
    private let onClose: () -> Void
    private let onDirections: (RoutePoint) -> Void
    private let isLoadingDetails: Bool
    private let isExpanded: Bool

    /// - Parameters:
    ///   - point: Dokunulan yer; başlık adıyla çizilir.
    ///   - isLoadingDetails: Ayrıntılar aranıyor; adın yanında yükleniyor göstergesi döner.
    ///   - isExpanded: Ayrıntılar gösteriliyor; bölüm kalan alanı doldurur.
    ///   - onClose: Kapat (X) düğmesi.
    ///   - onDirections: "Yol tarifi al".
    ///   - details: Yerin ayrıntıları; eşleşme yoksa boş görünüm.
    public init(
        point: RoutePoint,
        isLoadingDetails: Bool = false,
        isExpanded: Bool = false,
        onClose: @escaping () -> Void,
        onDirections: @escaping (RoutePoint) -> Void,
        @ViewBuilder details: () -> Details
    ) {
        self.point = point
        self.isLoadingDetails = isLoadingDetails
        self.isExpanded = isExpanded
        self.onClose = onClose
        self.onDirections = onDirections
        self.details = details()
    }

    public var body: some View {
        VStack(spacing: 0) {
            header
            // Ayrıntı görünümü (Google'ın kartı) kendi içinde kayar; dış kaydırma onu sıfır yüksekliğe indirir. Kısa
            // boyda alan kaplamaz (aranırken bile görünmez arama bileşenini taşır).
            details
                .frame(maxWidth: .infinity, maxHeight: isExpanded ? .infinity : 0, alignment: .top)
                .padding(.horizontal, Spacing.screenMargin)
            PrimaryButton("placeDetail.directions", icon: .directions, bundle: .onsarj) {
                onDirections(point)
            }
            .accessibilityIdentifier("placeDetail.directions")
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.vertical, Spacing.sm)
        }
        .frame(maxHeight: isExpanded ? .infinity : nil, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .accessibilityIdentifier("placeDetail")
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Text(verbatim: point.displayName ?? "")
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)
                .frame(minHeight: Spacing.minTapTarget, alignment: .leading)
                .layoutPriority(1)
            if isLoadingDetails {
                ProgressView()
                    .frame(minHeight: Spacing.minTapTarget)
                    .accessibilityLabel(Text("placeDetail.loading", bundle: .onsarj))
                    .accessibilityIdentifier("placeDetail.loading")
            }
            Spacer(minLength: 0)
            CircleIconButton(icon: .close, accessibilityLabel: Text("common.close", bundle: .onsarj), action: onClose)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.md)
    }
}

extension PlaceDetailView where Details == EmptyView {
    /// Ayrıntısız kart: yalnızca yerin adı ve "Yol tarifi al".
    public init(point: RoutePoint, onClose: @escaping () -> Void, onDirections: @escaping (RoutePoint) -> Void) {
        self.init(point: point, onClose: onClose, onDirections: onDirections) {
            EmptyView()
        }
    }
}

#Preview("Ayrıntısız") {
    PlaceDetailView(
        point: RoutePoint(
            kind: .place(
                name: "Ankara Bilkent Şehir Hastanesi", subtitle: nil,
                coordinate: GeoCoordinate(latitude: 39.9590, longitude: 32.7590))),
        onClose: {}, onDirections: { _ in }
    )
}

#Preview("Aranıyor") {
    PlaceDetailView(
        point: RoutePoint(
            kind: .place(
                name: "Anıtkabir", subtitle: nil, coordinate: GeoCoordinate(latitude: 39.9255, longitude: 32.8369))),
        isLoadingDetails: true,
        onClose: {}, onDirections: { _ in },
        details: { EmptyView() }
    )
}
