#if DEBUG
import DesignSystem
import OnsarjDomain
import SwiftUI

/// CLAUDE.md 6.7 test matrisi: Ayarlar listesi, Ekran ve görünüm, Hakkında; iPhone SE ve Pro Max × `Large` ve
/// `xxxLarge` × açık ve koyu. Başka özelliklerin sayfaları önizlemede boştur; onları uygulama katmanı verir.
struct SettingsPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    private enum Screen: String, CaseIterable {
        case list = "Liste"
        case display = "Ekran ve görünüm"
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
                onClose: {},
                destination: { _, _ in EmptyView() }
            )
        case .display:
            NavigationStack { DisplaySettingsPage(onBack: {}, onClose: {}) }
        case .about:
            NavigationStack { AboutPage(onOpenLicenses: {}, onBack: {}, onClose: {}) }
        }
    }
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
