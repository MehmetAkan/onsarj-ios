import OnsarjDomain
import SwiftUI

/// Ayarlar modalının kökü: liste ve ondan açılan sayfalar aynı modal içinde yığınla açılır.
///
/// Ayarlar'ın kendi sayfaları (Hesap, Ekran ve görünüm, Gizlilik ve veri, Hakkında, lisanslar) bu modüldedir. Başka
/// özelliklere ait sayfaları (araç, şarj ağları, plan seçenekleri) tanımaz: istenen sayfayı `SettingsDestination`
/// olarak bildirir, görünümü uygulama katmanı `destination` ile üretir. Uygulama katmanı o sayfayı özelliğin yığınsız
/// girişiyle, bu yığının yolu (`NavigationPath`) ve modalı kapatan kapanışla kurar; sayfa geri okuyla listeye döner,
/// X modalın tamamını kapatır (CLAUDE.md 5.3 notu). Araç eklenir veya silinirse sayfa üçüncü parametredeki kapanışı
/// çağırır: yığın listeye döner ve "Araç" satırının hedefi yenilenir.
///
/// Web bağlantıları (destek, politika, koşullar) uygulama içinde Safari görünümüyle açılır.
public struct SettingsView<Destination: View>: View {
    @State private var model: SettingsModel
    @State private var account: AccountModel
    @State private var path = NavigationPath()
    private let links: SettingsLinks
    private let locationAccess: LocationAccess
    private let formatPhoneNumber: @MainActor (String) -> String
    private let onSignedOut: () -> Void
    private let onSignIn: (() -> Void)?
    private let onClose: () -> Void
    private let destination: (SettingsDestination, Binding<NavigationPath>, @escaping () -> Void) -> Destination

    /// - Parameters:
    ///   - vehicleRepository: "Araç" satırının hedefi (etkin aracın ayarları veya "Araç ekle") buradan çözülür.
    ///   - accountRepository: Hesap bilgileri, çıkış ve hesap silme.
    ///   - links: Destek, gizlilik politikası ve kullanım koşulları adresleri.
    ///   - locationAccess: Konum izninin güncel durumu (Gizlilik ve veri).
    ///   - formatPhoneNumber: E.164 numarayı ekrandaki biçimine çevirir.
    ///   - onSignedOut: Çıkış yapıldı veya hesap silindi.
    ///   - onSignIn: Verilirse oturum misafirdir: "Hesap" satırı "Giriş yap / Kayıt ol" olur ve buna dokunulunca
    ///     çağrılır (K-30). Kayıt olununca `nil` verilir ve hesap yeniden okunur.
    ///   - onClose: X'e dokunuldu; modal kapatılmalı.
    ///   - destination: Başka bir özelliğin sayfası; yığının yolu ve "araçlar değişti" kapanışı verilir, sayfa yolun
    ///     son öğesidir.
    public init(
        vehicleRepository: any VehicleRepository,
        accountRepository: any AccountRepository,
        links: SettingsLinks,
        locationAccess: LocationAccess,
        formatPhoneNumber: @escaping @MainActor (String) -> String,
        onSignedOut: @escaping () -> Void,
        onSignIn: (() -> Void)? = nil,
        onClose: @escaping () -> Void,
        @ViewBuilder destination:
            @escaping (SettingsDestination, Binding<NavigationPath>, @escaping () -> Void)
            -> Destination
    ) {
        _model = State(initialValue: SettingsModel(vehicleRepository: vehicleRepository))
        _account = State(initialValue: AccountModel(repository: accountRepository))
        self.links = links
        self.locationAccess = locationAccess
        self.formatPhoneNumber = formatPhoneNumber
        self.onSignedOut = onSignedOut
        self.onSignIn = onSignIn
        self.onClose = onClose
        self.destination = destination
    }

    public var body: some View {
        NavigationStack(path: $path) {
            SettingsListPage(
                model: model,
                account: account,
                supportURL: links.support,
                onSignIn: onSignIn,
                onOpenPage: { path.append($0) },
                onOpen: { path.append($0) },
                onClose: onClose
            )
            .navigationDestination(for: SettingsPage.self, destination: page)
            .navigationDestination(for: SettingsDestination.self) { destination($0, $path, vehiclesDidChange) }
        }
        .opensWebLinksInApp()
        .task { await model.load() }
        .task(id: onSignIn == nil) { await account.load() }
    }

    @ViewBuilder
    private func page(_ page: SettingsPage) -> some View {
        switch page {
        case .account:
            accountPage
        case .accountDeletion:
            AccountDeletionPage(model: account, onDeleted: onSignedOut, onBack: pop, onClose: onClose)
        case .display:
            DisplaySettingsPage(onBack: pop, onClose: onClose)
        case .privacy:
            PrivacyPage(links: links, locationAccess: locationAccess, onBack: pop, onClose: onClose)
        case .about:
            AboutPage(
                termsURL: links.termsOfUse,
                onOpenLicenses: { path.append(SettingsPage.licenses) },
                onBack: pop,
                onClose: onClose
            )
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

    private var accountPage: some View {
        AccountPage(
            model: account,
            formatPhoneNumber: formatPhoneNumber,
            onOpenDeletion: { path.append(SettingsPage.accountDeletion) },
            onSignedOut: onSignedOut,
            onBack: pop,
            onClose: onClose
        )
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Araç eklendi veya silindi: listeye dönülür, "Araç" satırının hedefi yeniden okunur.
    private func vehiclesDidChange() {
        path = NavigationPath()
        Task { await model.vehiclesDidChange() }
    }
}

/// Ayarlar'ın kendi sayfaları.
enum SettingsPage: Hashable {
    case account
    case accountDeletion
    case display
    case privacy
    case about
    case licenses
    case license(OpenSourceLicense)
}
