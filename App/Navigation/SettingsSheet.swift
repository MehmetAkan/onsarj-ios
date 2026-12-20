import DesignSystem
import Foundation
import GarageFeature
import LocationKit
import PhoneNumbers
import ProfileFeature
import RoutePlanningFeature
import SwiftUI

/// Ayarlar modalı (ana sayfadaki menü düğmesi); tam yükseklikte.
///
/// Başka özelliklerin sayfaları (araç, şarj ağları, plan seçenekleri) Ayarlar'ın yığınında, o özelliklerin yığınsız
/// girişiyle açılır (CLAUDE.md 5.3 notu): Ayarlar yalnızca `SettingsDestination` bildirir, görünümü burası üretir ve
/// ona Ayarlar'ın yolunu, "araç eklendi/silindi" kapanışlarını ve modalı kapatan kapanışı verir. Geri okuyla
/// listeye dönülür,
/// X Ayarlar'ın tamamını kapatır; araç eklenince veya silinince Ayarlar listesine dönülür. Modal kapanınca ana
/// sayfadaki araç kartı yeniden yüklenir (`RootView`).
///
/// Ayarlar'ın tanımadığı modüllerden gelenler burada çevrilir: konum izni (`LocationKit`), telefon numarasının
/// biçimi (`PhoneNumbers`) ve Info.plist'teki dış bağlantı adresleri. Ayarlar yalnızca kayıtlı kullanıcıya açılır
/// (K-30 ek notu); misafir menü düğmesine dokununca küçük modal açılır.
struct SettingsSheet: View {
    let dependencies: AppDependencies
    let onSignedOut: () -> Void
    let onClose: () -> Void

    @State private var locationAccess = LocationAccess.notDetermined

    var body: some View {
        SettingsView(
            vehicleRepository: dependencies.vehicleRepository,
            accountRepository: dependencies.accountRepository,
            appConfig: dependencies.appConfig,
            consentRepository: dependencies.consentRepository,
            links: SettingsLinks(infoDictionary: Bundle.main.infoDictionary ?? [:]),
            locationAccess: locationAccess,
            formatPhoneNumber: formatPhoneNumber,
            onSignedOut: onSignedOut,
            onClose: onClose,
            destination: destination
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
        .task {
            for await authorization in dependencies.locationSource.authorizationUpdates() {
                locationAccess = LocationAccess(authorization)
            }
        }
    }

    /// E.164 numara, cihazın ülkesinin biçimiyle: "+90 532 123 45 67".
    private func formatPhoneNumber(_ e164: String) -> String {
        let formatter = dependencies.phoneNumberFormatter
        let parsed = formatter.parse(e164, for: formatter.defaultCountry())
        return "+\(parsed.country.dialCode) \(parsed.formatted)"
    }

    @ViewBuilder
    private func destination(
        _ destination: SettingsDestination,
        path: Binding<NavigationPath>,
        onVehiclesChanged: @escaping (SettingsVehicleChange) -> Void
    ) -> some View {
        switch destination {
        case .vehicleSettings(let vehicleID):
            garageFlow(.vehicleSettings(vehicleID), path: path, onVehiclesChanged: onVehiclesChanged)
        case .addVehicle:
            garageFlow(.addVehicle, path: path, onVehiclesChanged: onVehiclesChanged)
        case .chargingNetworks:
            routePreferencesFlow(.chargingNetworks, path: path)
        case .planOptions:
            routePreferencesFlow(.planOptions, path: path)
        }
    }

    private func garageFlow(
        _ entry: GarageHostedFlow.Entry,
        path: Binding<NavigationPath>,
        onVehiclesChanged: @escaping (SettingsVehicleChange) -> Void
    ) -> some View {
        GarageHostedFlow(
            entry: entry,
            repository: dependencies.vehicleRepository,
            catalog: dependencies.vehicleCatalog,
            appConfig: dependencies.appConfig,
            path: path,
            onAdded: { onVehiclesChanged(.added) },
            onDeleted: { onVehiclesChanged(.deleted) },
            onClose: onClose
        )
    }

    private func routePreferencesFlow(
        _ entry: RoutePreferencesHostedFlow.Entry,
        path: Binding<NavigationPath>
    ) -> some View {
        RoutePreferencesHostedFlow(
            entry: entry,
            preferencesStore: dependencies.routePreferencesStore,
            networkCatalog: dependencies.chargingNetworkCatalog,
            stationRepository: dependencies.stationRepository,
            path: path,
            onClose: onClose
        )
    }
}

extension LocationAccess {
    /// Konum modülündeki izin durumu, Ayarlar'da gösterilen haliyle.
    init(_ authorization: LocationAuthorization) {
        switch authorization {
        case .notDetermined: self = .notDetermined
        case .denied: self = .denied
        case .authorized: self = .whileUsing
        }
    }
}
