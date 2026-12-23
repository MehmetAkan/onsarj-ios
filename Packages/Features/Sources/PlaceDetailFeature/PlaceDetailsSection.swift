import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Yer kartının ayrıntı bölümü (`PlaceDetailView`'un `details`'i): fotoğraflar, puan, çalışma saatleri, adres,
/// telefon, web sitesi ve kaynak atıfları. Veri backend'den gelir (`PlaceDetailsProviding`, `GET /places/details`);
/// cihazda saklanmaz.
///
/// Durumunu `onStatusChange` ile bildirir: istek sürerken `searching` (kart kısa, gösterge döner), bilgi gelince
/// `shown` (kart büyür), eşleşme yok, hata ya da boş bilgi `hidden` (kart kısa kalır). Yorum ve oy sayısı kaynaklardan
/// gelmediği için hiç gösterilmez. Atıflar lisans şartıdır, her zaman görünür.
public struct PlaceDetailsSection: View {
    /// Bölümün durumu; kart boyunu ve yükleniyor göstergesini sunan katman ayarlar.
    public enum Status: Equatable, Sendable {
        case searching
        case shown
        case hidden
    }

    @State private var model: PlaceDetailsModel
    private let onStatusChange: (Status) -> Void
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - point: Haritada dokunulan yer; adı ve konumuyla aranır.
    ///   - provider: Ayrıntının kaynağı.
    ///   - onStatusChange: Durum her değiştiğinde ve ilk çizimde çağrılır.
    public init(
        point: RoutePoint, provider: any PlaceDetailsProviding, onStatusChange: @escaping (Status) -> Void = { _ in }
    ) {
        _model = State(initialValue: PlaceDetailsModel(point: point, provider: provider))
        self.onStatusChange = onStatusChange
    }

    public var body: some View {
        content
            .task { await model.load() }
            .onChange(of: status, initial: true) { _, status in onStatusChange(status) }
    }

    private var status: Status {
        switch model.state {
        case .loading: .searching
        case .loaded: .shown
        case .unavailable: .hidden
        }
    }

    @ViewBuilder
    private var content: some View {
        if case .loaded(let details) = model.state {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    if !model.visiblePhotos.isEmpty {
                        PlacePhotoStrip(photos: model.visiblePhotos, onFailure: model.photoFailed)
                    }
                    PlaceInfoRows(details: details)
                    PlaceAttributions(attributions: details.attributions)
                }
                .padding(.bottom, Spacing.md)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier("placeDetail.details")
        } else {
            // Boş görünüm çizim ağacına girmez ve `.task` hiç başlamaz; istek için yer kaplamayan bir görünüm kalır.
            Color.clear.frame(height: 0)
        }
    }
}
