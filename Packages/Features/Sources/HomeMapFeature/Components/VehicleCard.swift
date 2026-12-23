import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Ana sayfadaki araç kartı: etkin araç, batarya yüzdesi, tahmini menzil ve yüzde çubuğu.
///
/// Haller (`VehicleCardModel.State`):
/// - **Yükleniyor:** kartın alanı korunur, içerik görünmez.
/// - **Araç var:** üstte araç adı (dokununca araç değiştirme) ve plan seçenekleri simgesi; ortada yüzde, menzil ve
///   araç görseli; altta çubuk. Görsel yoksa, yüklenemezse veya yazı boyutu `xxxLarge` ve
///   üstündeyse görsel alanı hiç çizilmez, yazılar tüm genişliği kullanır.
/// - **Araç yok:** kart zemini çizilmez; sayfa zemininde örtülü araç görseli (`Illustration.addVehiclePrompt`) ve
///   altında tam genişlikte, açık zeminli "Araç ekle" düğmesi (`ActionTileButton`) durur; yazı boyutu `xxxLarge` ve
///   üstündeyse yalnızca düğme kalır.
/// - **Hata:** kısa açıklama ve "Tekrar dene".
///
/// Araç yok dışındaki haller aynı yüksekliği korur: kart, dolu halin satırlarıyla aynı yazı tiplerinden oluşan
/// görünmez bir ölçü iskeletinin (`sizer`) boyutunu alır; böylece yükleme, hata ve dolu hal arasında yer atlamaz ve
/// yükseklik yazı boyutuyla birlikte değişir. Araç yok hali kendi yüksekliğindedir; araç eklenince dolu kart onun
/// yerine geçer ve sayfa yüksekliği bir kez değişir.
///
/// Kart ekran açmaz; kullanıcının isteği kapanışlarla dışarı bildirilir.
struct VehicleCard: View {
    let model: VehicleCardModel
    let onSwitchVehicle: () -> Void
    let onOptions: () -> Void
    let onAddVehicle: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    /// Yüzde ve menzil bloğunun yüksekliği; araç görseli bu yüksekliğe sığdırılır.
    @State private var readoutHeight: CGFloat = 0

    var body: some View {
        switch model.state {
        case .empty:
            empty
        case .loading:
            card { sizer }
        case .loaded(let vehicle, let level):
            card {
                ZStack(alignment: .topLeading) {
                    sizer
                    loaded(vehicle, level: level)
                }
            }
        case .failed:
            card { sizer.overlay { failed } }
        }
    }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.backgroundCard, in: cardShape)
            .clipShape(cardShape)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card)
    }

    // MARK: - Ölçü iskeleti

    /// Dolu halin satır yapısı, görünmez. Satırlar boş bir boşluk karakteriyle ölçülür; metin göstermez.
    private var sizer: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Self.measuringLine(Typography.headline)
                Self.measuringLine(Typography.secondary)
            }
            .frame(minHeight: Spacing.minTapTarget)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Self.measuringLine(Typography.numericLarge)
                Self.measuringLine(Typography.numeric)
            }
            Color.clear.frame(height: Spacing.minTapTarget)
        }
        .frame(maxWidth: .infinity)
        .hidden()
        .accessibilityHidden(true)
    }

    private static func measuringLine(_ font: Font) -> some View {
        Text(verbatim: " ").font(font)
    }

    // MARK: - Araç var

    private func loaded(_ vehicle: Vehicle, level: BatteryLevel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            header(vehicle)
            HStack(alignment: .center, spacing: Spacing.md) {
                readout(vehicle, level: level)
                if dynamicTypeSize < .xxxLarge, let url = vehicle.imageURL {
                    vehicleImage(url)
                }
            }
            BatteryLevelSlider(
                percent: level.percent, fillColor: Self.batteryColor(level),
                accessibilityLabel: Text("vehicleCard.batteryLevel", bundle: .onsarj), onChange: model.updateLevel
            ) {
                Task { await model.commitLevel() }
            }
        }
    }

    private func header(_ vehicle: Vehicle) -> some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            switchVehicleButton(vehicle)
                .frame(maxWidth: .infinity, alignment: .leading)

            optionsButton
        }
    }

    /// Plan seçenekleri: kartın gri zemininde beyaz daire içinde simge (`SavedPlaceTile`'daki simge dairesi gibi).
    /// `CircleIconButton` kart zemininde çizildiği için burada görünmezdi.
    private var optionsButton: some View {
        Button(action: onOptions) {
            AppIcon.options
                .font(Typography.button)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .background(Theme.backgroundSheet, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.floatingMap)
        .accessibilityLabel(Text("home.action.options", bundle: .onsarj))
    }

    /// Araç adının altındaki satır: etkin sürüş profilinin adı. Donanım paketi araç ayarlarında görünür.
    static func subtitle(for vehicle: Vehicle) -> String {
        vehicle.activeProfile.name
    }

    /// Araç adı, aşağı ok ve hemen altındaki etkin profil adı tek düğmedir; iki satır birlikte dokunma
    /// alanını sağlar.
    private func switchVehicleButton(_ vehicle: Vehicle) -> some View {
        Button(action: onSwitchVehicle) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(spacing: Spacing.xs) {
                    Text(vehicle.displayName)
                        .font(Typography.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                    AppIcon.dropdown
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
                Text(Self.subtitle(for: vehicle))
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.leading)
            }
            .frame(minHeight: Spacing.minTapTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("vehicleCard.switchVehicle", bundle: .onsarj))
    }

    private func readout(_ vehicle: Vehicle, level: BatteryLevel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(PercentText.emphasized(level.percent, locale: locale))
                .font(Typography.numericLarge)
                .foregroundStyle(Theme.textPrimary)
            Text(rangeText(vehicle, level: level))
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            readoutHeight = height
        }
        .accessibilityElement(children: .combine)
    }

    /// Görsel yalnızca yüklendiğinde yer kaplar; yüklenirken ve başarısız olunca alan hiç çizilmez.
    private func vehicleImage(_ url: URL) -> some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: readoutHeight)
            }
        }
        .accessibilityHidden(true)
    }

    /// Çubuğun dolgusu: `BatteryLevel.band`'den; eşikler Domain'de.
    static func batteryColor(_ level: BatteryLevel) -> Color {
        switch level.band {
        case .low: Theme.batteryLow
        case .medium: Theme.batteryMedium
        case .high: Theme.batteryHigh
        }
    }

    private func rangeText(_ vehicle: Vehicle, level: BatteryLevel) -> String {
        let format = String(localized: "vehicleCard.range", bundle: .onsarj)
        return String.localizedStringWithFormat(format, vehicle.estimatedRangeKm(at: level))
    }

    // MARK: - Araç yok

    /// Örtülü araç görseli ve altında "Araç ekle". Kart zemini yoktur: düğmenin zemini kartla aynı tondadır
    /// (`Theme.backgroundCard`) ve kartın içinde kaybolurdu. Görsel doğal ölçüsünü aşmaz, dar ekranda küçülür; yazı
    /// boyutu `xxxLarge` ve üstündeyse görsel çizilmez, yalnızca düğme kalır.
    private var empty: some View {
        VStack(spacing: Spacing.md) {
            if dynamicTypeSize < .xxxLarge {
                Illustration.addVehiclePrompt
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: Self.illustrationMaxWidth)
                    .accessibilityHidden(true)
            }
            // Düğme dikeyde genişleyebilir (`ActionTileButton`); kendi yüksekliğinde kalır.
            ActionTileButton("vehicleCard.addVehicle", icon: .add, bundle: .onsarj, action: onAddVehicle)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    /// Görselin en geniş hali: asset'in doğal genişliği (pt). Büyütülmez, büyük telefonda bulanıklaşmaz.
    private static let illustrationMaxWidth: CGFloat = 280

    // MARK: - Hata

    private var failed: some View {
        VStack(spacing: Spacing.md) {
            Text("vehicleCard.loadFailed", bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            PrimaryButton("common.retry", bundle: .onsarj) {
                Task { await model.reload() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: her hal, iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu.
///
/// Dolu haller görselsizdir: araç görseli backend'den gelir (K-24), önizlemede gerçek bir adres yok.
struct VehicleCardPreviews: PreviewProvider {
    private struct Case: Identifiable {
        let name: String
        let content: PreviewVehicleRepository.Content
        let percent: Int?
        var id: String { name }
    }

    private static let cases = [
        Case(name: "Dolu · %15", content: .vehicle(PreviewVehicleRepository.dolphin), percent: 15),
        Case(name: "Dolu · %30 (başlangıç)", content: .vehicle(PreviewVehicleRepository.dolphin), percent: nil),
        Case(name: "Dolu · %80", content: .vehicle(PreviewVehicleRepository.dolphin), percent: 80),
        Case(name: "Araç yok", content: .noVehicles, percent: nil),
        Case(name: "Hata", content: .failure, percent: nil),
        Case(name: "Yükleniyor", content: .pending, percent: nil),
    ]
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    static var previews: some View {
        ForEach(cases) { item in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        card(item)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName(
                                "\(item.name) · \(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")"
                            )
                    }
                }
            }
        }
    }

    @MainActor
    private static func card(_ item: Case) -> some View {
        let model = VehicleCardModel(
            repository: PreviewVehicleRepository(content: item.content),
            batteryStore: PreviewBatteryLevelStore(percent: item.percent)
        )
        return VehicleCard(model: model, onSwitchVehicle: {}, onOptions: {}, onAddVehicle: {})
            .task { await model.load() }
            .padding(Spacing.screenMargin)
            .frame(maxHeight: .infinity)
            .background(Theme.backgroundSheet)
    }
}
#endif
