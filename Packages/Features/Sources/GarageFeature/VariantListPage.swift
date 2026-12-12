import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Modelin varyantları. Satıra dokunmak aracı **onaysız** ekler: eklerken satırda ilerleme göstergesi,
/// diğer satırlar pasif. Başarılıysa modal kapanır; hata olursa "Araç eklenemedi" (garaj doluysa sınır metni) ve
/// sayfada kalınır.
///
/// Varyantların kaynak atıfları (sözleşme: "Gösterilmesi gereken kaynak atfı") listenin altında küçük ikincil metin
/// olarak gösterilir; farklı her atıf bir kez, ilk görüldüğü sırayla.
struct VariantListPage: View {
    let model: AddVehicleModel
    let vehicleModel: VehicleModel
    let onAdded: () -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.lg)
        }
        .garagePage(Text(verbatim: vehicleModel.name), onBack: onBack, onClose: onClose)
        .task { await model.loadVariants(of: vehicleModel) }
    }

    @ViewBuilder private var content: some View {
        switch model.variants[vehicleModel.id] ?? .loading {
        case .loading:
            ProgressView().frame(maxWidth: .infinity).padding(.top, Spacing.xl)
        case .failed:
            LoadFailureView(messageKey: "garage.catalogLoadFailed") {
                Task { await model.loadVariants(of: vehicleModel) }
            }
        case .loaded(let variants):
            VStack(alignment: .leading, spacing: Spacing.md) {
                CatalogList(items: variants) { variant in
                    VariantRow(
                        variant: variant,
                        summary: GarageText.variantSummary(variant, locale: locale),
                        isAdding: model.addingVariantID == variant.id
                    ) {
                        Task { if await model.add(variant) { onAdded() } }
                    }
                    .disabled(model.addingVariantID != nil)
                }
                ForEach(Self.attributions(of: variants), id: \.self) { attribution in
                    Text(verbatim: GarageText.attribution(attribution))
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, Spacing.lg)
                }
            }
        }
    }

    /// Farklı atıflar, ilk görüldüğü sırayla.
    static func attributions(of variants: [VehicleVariant]) -> [String] {
        variants.compactMap(\.attribution)
            .reduce(into: []) { unique, attribution in
                if !unique.contains(attribution) { unique.append(attribution) }
            }
    }
}
