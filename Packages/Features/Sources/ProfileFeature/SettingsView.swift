import OnsarjDomain
import SwiftUI

/// Ayarlar modalının kökü: liste ve ondan açılan sayfalar aynı modal içinde yığınla açılır.
///
/// Ayarlar'ın kendi sayfaları (Ekran ve görünüm, Hakkında, lisanslar) bu modüldedir. Başka özelliklere ait sayfaları
/// (araç, şarj ağları, plan seçenekleri) tanımaz: istenen sayfayı `SettingsDestination` olarak bildirir, görünümü
/// uygulama katmanı `destination` ile üretir. Uygulama katmanı o sayfayı özelliğin yığınsız girişiyle, bu yığının yolu
/// (`NavigationPath`) ve modalı kapatan kapanışla kurar; sayfa geri okuyla listeye döner, X modalın tamamını kapatır
/// (CLAUDE.md 5.3 notu).
public struct SettingsView<Destination: View>: View {
    @State private var model: SettingsModel
    @State private var path = NavigationPath()
    private let onClose: () -> Void
    private let destination: (SettingsDestination, Binding<NavigationPath>) -> Destination

    /// - Parameters:
    ///   - vehicleRepository: "Araç" satırının hedefi (etkin aracın ayarları veya "Araç ekle") buradan çözülür.
    ///   - onClose: X'e dokunuldu; modal kapatılmalı.
    ///   - destination: Başka bir özelliğin sayfası; yığının yolu verilir, sayfa onun son öğesidir.
    public init(
        vehicleRepository: any VehicleRepository,
        onClose: @escaping () -> Void,
        @ViewBuilder destination: @escaping (SettingsDestination, Binding<NavigationPath>) -> Destination
    ) {
        _model = State(initialValue: SettingsModel(vehicleRepository: vehicleRepository))
        self.onClose = onClose
        self.destination = destination
    }

    public var body: some View {
        NavigationStack(path: $path) {
            SettingsListPage(
                model: model, onOpenPage: { path.append($0) }, onOpen: { path.append($0) }, onClose: onClose
            )
            .navigationDestination(for: SettingsPage.self, destination: page)
            .navigationDestination(for: SettingsDestination.self) { destination($0, $path) }
        }
        .task { await model.load() }
    }

    @ViewBuilder
    private func page(_ page: SettingsPage) -> some View {
        switch page {
        case .display:
            DisplaySettingsPage(onBack: pop, onClose: onClose)
        case .about:
            AboutPage(onOpenLicenses: { path.append(SettingsPage.licenses) }, onBack: pop, onClose: onClose)
        case .licenses:
            OpenSourceLicensesPage(
                onOpen: { path.append(SettingsPage.license($0)) },
                onBack: pop,
                onClose: onClose
            )
        case .license(let license):
            LicenseTextPage(license: license, onBack: pop, onClose: onClose)
        }
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
}

/// Ayarlar'ın kendi sayfaları.
enum SettingsPage: Hashable {
    case display
    case about
    case licenses
    case license(OpenSourceLicense)
}
