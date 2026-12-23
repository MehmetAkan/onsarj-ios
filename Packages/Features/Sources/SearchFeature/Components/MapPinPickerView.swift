import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Haritada iğneyle yer seçme ekranı (kayıt kipinde "Haritada seç"): tam ekran harita, ortada sabit iğne, altta
/// iğnenin adresi ve "Bu konumu kaydet".
///
/// Kullanıcı haritayı kaydırır; harita durunca iğnenin altındaki adres alınır (`MapPinPickerModel`). Adres alınırken
/// düğme kapalıdır; adres bulunamazsa nokta "Seçilen konum" adıyla kaydedilebilir. Sağ üstte kapat, kartın üstünde
/// "Konumuma dön" durur; Mapbox bilgi butonu bu butonla aynı hizadadır (CLAUDE.md 7).
struct MapPinPickerView: View {
    @State private var model: MapPinPickerModel
    /// "Konumuma dön" butonunun alt kenarı (pencere koordinatı); Mapbox bilgi butonu bu hizaya yerleşir.
    @State private var floatingButtonBottom: CGFloat = 0

    private let onClose: () -> Void
    private let onConfirm: (RoutePoint) -> Void

    init(model: MapPinPickerModel, onClose: @escaping () -> Void, onConfirm: @escaping (RoutePoint) -> Void) {
        _model = State(initialValue: model)
        self.onClose = onClose
        self.onConfirm = onConfirm
    }

    var body: some View {
        ZStack {
            MapView(
                camera: model.camera,
                userLocation: model.userLocation,
                controlsLayout: controlsLayout,
                stations: MapStations(onCameraIdle: { box, _ in model.cameraDidIdle(box) })
            )
            .overlay { CenterPin(icon: SearchSavedPlaceText.icon(of: model.kind)) }
            .ignoresSafeArea()

            FloatingMapButton(icon: .close, accessibilityLabel: "common.close", bundle: .onsarj, action: onClose)
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.top, Spacing.sm)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .trailing, spacing: Spacing.md) {
                FloatingMapButton(
                    icon: .recenter, accessibilityLabel: "home.map.accessibility.recenter", bundle: .onsarj,
                    iconRotation: FloatingMapButton.recenterRotation(isFollowing: model.camera.isFollowingUser),
                    action: model.recenter
                )
                .onGeometryChange(for: CGFloat.self) {
                    $0.frame(in: .global).maxY
                } action: {
                    floatingButtonBottom = $0
                }
                .padding(.horizontal, Spacing.screenMargin)
                card
            }
        }
        .task { await model.trackLocation() }
        .task(id: model.center) { await model.resolveAddress() }
    }

    private var controlsLayout: MapControlsLayout {
        MapControlsLayout(
            top: Spacing.sm,
            horizontalMargin: Spacing.screenMargin,
            rowHeight: Spacing.minTapTarget,
            spacing: Spacing.sm,
            attributionBottomY: floatingButtonBottom > 0 ? floatingButtonBottom : nil
        )
    }

    // MARK: - Kart

    private var card: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(titleKey, bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            addressRow
            PrimaryButton("mapPicker.confirm", bundle: .onsarj) {
                if let point = model.pickedPoint(fallbackName: fallbackName) {
                    onConfirm(point)
                }
            }
            .disabled(model.pickedPoint(fallbackName: fallbackName) == nil)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet)
                .fill(Theme.backgroundSheet)
                .shadow(color: Theme.shadowFloating, radius: Spacing.sm)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var addressRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.md) {
            AppIcon.place
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                addressTitle
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                if case .found(let point) = model.address, let subtitle = point.subtitle {
                    Text(subtitle)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
            if model.address == .resolving {
                ProgressView()
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var addressTitle: some View {
        switch model.address {
        case .idle: Text("mapPicker.hint", bundle: .onsarj)
        case .resolving: Text("mapPicker.resolving", bundle: .onsarj)
        case .found(let point): Text(point.displayName ?? fallbackName)
        case .unavailable: Text("mapPicker.pinnedLocation", bundle: .onsarj)
        }
    }

    private var fallbackName: String {
        String(localized: "mapPicker.pinnedLocation", bundle: .onsarj)
    }

    private var titleKey: LocalizedStringKey {
        switch model.kind {
        case .home: "search.save.home"
        case .work: "search.save.work"
        case .other: "search.save.other"
        }
    }
}

/// Haritanın ortasındaki iğne: dolu daire içinde türün simgesi ve altında sap. Sapın ucu tam ortadadır; ortada küçük
/// bir nokta yere değdiği yeri gösterir. Dokunmaları haritaya bırakır.
private struct CenterPin: View {
    let icon: AppIcon

    @ScaledMetric(relativeTo: .body) private var head = Spacing.minTapTarget
    private let stem = Spacing.md

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.shadowFloating)
                .frame(width: Spacing.sm, height: Spacing.sm)
            VStack(spacing: 0) {
                icon
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.onActionPrimary)
                    .frame(width: head, height: head)
                    .background(Circle().fill(Theme.actionPrimary))
                    .shadow(color: Theme.shadowFloating, radius: Spacing.sm, y: Spacing.xs)
                Capsule()
                    .fill(Theme.actionPrimary)
                    .frame(width: Spacing.xs, height: stem)
            }
            .offset(y: -(head + stem) / 2)
        }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(Text("mapPicker.accessibility.pin", bundle: .onsarj))
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × `Large` ve `xxxLarge`. Önizlemede harita boş görünür (Mapbox
/// önizlemede çizilmez); kart, iğne ve butonların yerleşimi denetlenir.
struct MapPinPickerViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        ForEach(devices, id: \.self) { device in
            ForEach(typeSizes, id: \.self) { typeSize in
                MapPinPickerView(
                    model: MapPinPickerModel(
                        kind: .home, start: GeoCoordinate(latitude: 37.0345, longitude: 30.6104),
                        places: PreviewSearchSources.sources.places,
                        locationUpdates: PreviewSearchSources.sources.locationUpdates),
                    onClose: {}, onConfirm: { _ in }
                )
                .environment(\.dynamicTypeSize, typeSize)
                .previewDevice(PreviewDevice(rawValue: device))
                .previewDisplayName("\(device) · \(typeSize)")
            }
        }
    }
}
#endif
