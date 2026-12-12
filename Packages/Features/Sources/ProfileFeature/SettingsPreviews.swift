#if DEBUG
import DesignSystem
import OnsarjDomain
import SwiftUI

/// CLAUDE.md 6.7 test matrisi: Ayarlar listesi, Hesap, hesap silme, Ekran ve görünüm, Gizlilik ve veri, Hakkında;
/// iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu. Başka özelliklerin sayfaları önizlemede boştur; onları
/// uygulama katmanı verir.
struct SettingsPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    private enum Screen: String, CaseIterable {
        case list = "Liste"
        case account = "Hesap"
        case accountDeletion = "Hesabı sil"
        case display = "Ekran ve görünüm"
        case privacy = "Gizlilik ve veri"
        case about = "Hakkında"
    }

    static var previews: some View {
        ForEach(Screen.allCases, id: \.self) { screen in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        content(screen)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName(
                                "\(screen.rawValue) · \(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")"
                            )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private static func content(_ screen: Screen) -> some View {
        switch screen {
        case .list:
            SettingsView(
                vehicleRepository: PreviewSettingsVehicles(),
                accountRepository: PreviewSettingsAccount(),
                links: links,
                locationAccess: .whileUsing,
                formatPhoneNumber: { _ in PreviewSettingsAccount.formattedPhone },
                onSignedOut: {},
                onClose: {},
                destination: { _, _, _ in EmptyView() }
            )
        case .account:
            PreviewAccountPages(showsDeletion: false)
        case .accountDeletion:
            PreviewAccountPages(showsDeletion: true)
        case .display:
            NavigationStack { DisplaySettingsPage(onBack: {}, onClose: {}) }
        case .privacy:
            NavigationStack { PrivacyPage(links: links, locationAccess: .denied, onBack: {}, onClose: {}) }
        case .about:
            NavigationStack {
                AboutPage(termsURL: links.termsOfUse, onOpenLicenses: {}, onBack: {}, onClose: {})
            }
        }
    }
}

/// Önizleme adresleri.
private let links = SettingsLinks(infoDictionary: [
    SettingsLinks.Key.support: "https://example.com/support",
    SettingsLinks.Key.privacyPolicy: "https://example.com/privacy",
    SettingsLinks.Key.termsOfUse: "https://example.com/terms",
])

/// Hesap sayfası veya hesap silme sayfası; model önizleme deposundan yüklenir.
private struct PreviewAccountPages: View {
    let showsDeletion: Bool
    @State private var model = AccountModel(repository: PreviewSettingsAccount())

    var body: some View {
        NavigationStack {
            if showsDeletion {
                AccountDeletionPage(model: model, onDeleted: {}, onBack: {}, onClose: {})
            } else {
                AccountPage(
                    model: model,
                    formatPhoneNumber: { _ in PreviewSettingsAccount.formattedPhone },
                    onOpenDeletion: {},
                    onSignedOut: {},
                    onBack: {},
                    onClose: {}
                )
            }
        }
        .task { await model.load() }
    }
}

/// Önizleme için hesap deposu: hesabı okur, yazma işlemleri desteklenmez (CLAUDE.md 2.3).
private struct PreviewSettingsAccount: AccountRepository {
    struct Unsupported: Error {}

    static let formattedPhone = "+90 532 123 45 67"

    let supportsEmail = true

    func account() async throws -> UserAccount {
        UserAccount(
            id: UserAccount.ID("usr_preview"),
            supportID: "3052735",
            fullName: "İlknur Yılmaz Karaosmanoğlu",
            phoneNumber: "+905321234567",
            email: nil,
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    func updateName(_ fullName: String) async throws -> UserAccount { throw Unsupported() }
    func updateEmail(_ email: String?) async throws -> UserAccount { throw Unsupported() }
    func signOut() async throws { throw Unsupported() }
    func deleteAccount() async throws { throw Unsupported() }
}

/// Önizleme için araç deposu: araç yoktur, yazma işlemleri desteklenmez (CLAUDE.md 2.3).
private struct PreviewSettingsVehicles: VehicleRepository {
    struct Unsupported: Error {}

    func vehicles() async throws -> [Vehicle] { [] }
    func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle { throw Unsupported() }
    func deleteVehicle(_ id: Vehicle.ID) async throws { throw Unsupported() }
    func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle { throw Unsupported() }
    func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle { throw Unsupported() }
    func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unsupported()
    }
    func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unsupported()
    }
    func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unsupported()
    }
}
#endif
