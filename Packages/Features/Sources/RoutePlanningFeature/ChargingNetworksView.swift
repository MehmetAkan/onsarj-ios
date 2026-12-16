import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Şarj ağları sayfası: tercih edilen ve kaçınılan ağlar, her birinin altında "+ … ekle" satırı. Kalıcı kaçınılan
/// istasyon varsa üçüncü bölümde listelenir (ad, ağ, kaldırma); istasyonlar yalnızca plandan ("Durağı düzenle")
/// eklendiği için ekleme satırı yoktur ve liste boşken bölüm görünmez.
struct ChargingNetworksView: View {
    let model: RoutePreferencesModel
    let onAdd: (NetworkPickerMode) -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            PreferencesLoadContent(model: model) { sections }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            ModalHeader(
                Text("networks.title", bundle: .onsarj),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )
            .background(Theme.backgroundSheet)
        }
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
        .preferencesSaveFailure(model, leadingButton: true)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            section(title: "networks.preferred", note: "networks.preferred.note") {
                ForEach(model.preferences.preferredNetworks, id: \.self) { networkID in
                    NetworkRow(name: model.name(for: networkID)) { model.remove(networkID) }
                    InsetDivider()
                }
                AddRowButton(Text("networks.addPreferred", bundle: .onsarj)) { onAdd(.prefer) }
            }
            section(title: "networks.avoided", note: "networks.avoided.note") {
                ForEach(model.preferences.avoidedNetworks, id: \.self) { networkID in
                    NetworkRow(name: model.name(for: networkID)) { model.remove(networkID) }
                    InsetDivider()
                }
                AddRowButton(Text("networks.addAvoided", bundle: .onsarj)) { onAdd(.avoid) }
            }
            if !model.preferences.avoidedStationIDs.isEmpty {
                section(title: "networks.avoidedStations", note: "networks.avoidedStations.note") {
                    ForEach(model.preferences.avoidedStationIDs, id: \.self) { stationID in
                        NetworkRow(station: model.station(for: stationID)) {
                            model.removeAvoidedStation(stationID)
                        }
                        if stationID != model.preferences.avoidedStationIDs.last {
                            InsetDivider()
                        }
                    }
                }
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.lg)
    }

    private func section(
        title: LocalizedStringKey,
        note: LocalizedStringKey,
        @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title, bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(note, bundle: .onsarj)
                .font(Typography.caption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                rows()
            }
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
        }
    }
}
