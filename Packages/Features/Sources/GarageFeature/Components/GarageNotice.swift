import DesignSystem
import Foundation
import Localization
import OnsarjDomain
import SwiftUI

/// Garaj ekranlarının üstünde kısa süre görünen hata bildirimi (`StatusToast`). Her bildirimin kimliği yenidir;
/// aynı bildirim art arda da gösterilir.
struct GarageNotice: Equatable, Identifiable {
    enum Kind: Equatable {
        /// Yazma başarısız; ekrandaki değer eski haline döndü.
        case saveFailed
        /// Katalogdan araç eklenemedi.
        case addFailed
        /// Garaj dolu; sınır yapılandırmadan, bilinmiyorsa `nil`.
        case garageFull(limit: Int?)
        /// Aracın profil sayısı dolu; sınır yapılandırmadan, bilinmiyorsa `nil`.
        case profilesFull(limit: Int?)
        /// Standart profil silinemez.
        case cannotDeleteStandardProfile
    }

    let id = UUID()
    let kind: Kind

    fileprivate var message: String {
        switch kind {
        case .saveFailed: GarageText.localized("common.saveFailed")
        case .addFailed: GarageText.localized("garage.addFailed")
        case .garageFull(let limit): Self.limited("garage.garageFull", limit: limit)
        case .profilesFull(let limit): Self.limited("drivingProfile.error.profilesFull", limit: limit)
        case .cannotDeleteStandardProfile: GarageText.localized("drivingProfile.error.cannotDeleteStandard")
        }
    }

    /// Sınır biliniyorsa sayılı metin ("En çok 10 araç…"), bilinmiyorsa sayısız metin (`<anahtar>.noLimit`).
    private static func limited(_ key: String, limit: Int?) -> String {
        guard let limit else { return GarageText.localized("\(key).noLimit") }
        return String.localizedStringWithFormat(GarageText.localized(key), limit)
    }
}

/// Garaj sınırları: backend'in açılış yapılandırmasındaki `limits` (K-14). Yapılandırma alınamadıysa ya da anahtar
/// yoksa sınır bilinmez (`nil`); istemci sayıyı uydurmaz.
struct GarageLimits: Sendable {
    /// `AppConfig.limits` anahtarları (sözleşme: `app-config.limits`).
    static let maxVehiclesKey = "max_vehicles"
    static let maxProfilesKey = "max_profiles"

    let config: any AppConfigProviding

    func maxVehicles() async -> Int? {
        await config.currentConfig()?.limits[Self.maxVehiclesKey]
    }

    func maxProfiles() async -> Int? {
        await config.currentConfig()?.limits[Self.maxProfilesKey]
    }

    /// Yazma hatasının bildirimi: sınır ve standart profil hataları kendi metniyle, diğerleri `fallback`.
    func notice(for error: any Error, fallback: GarageNotice.Kind) async -> GarageNotice {
        switch error as? VehicleRepositoryError {
        case .garageFull: GarageNotice(kind: .garageFull(limit: await maxVehicles()))
        case .profilesFull: GarageNotice(kind: .profilesFull(limit: await maxProfiles()))
        case .cannotDeleteStandardProfile: GarageNotice(kind: .cannotDeleteStandardProfile)
        default: GarageNotice(kind: fallback)
        }
    }
}

extension View {
    /// Varsa bildirimi sayfanın üstünde kırmızı bildirimle (`StatusToast`) gösterir.
    /// - Parameter leadingButton: Görünen sayfanın üst çubuğunda geri oku var mı; bildirim okun sağına oturur.
    func garageNotice(
        _ notice: GarageNotice?, leadingButton: Bool, onDismiss: @escaping () -> Void
    ) -> some View {
        statusToast(
            notice.map { StatusToast(.error, message: $0.message, id: $0.id) },
            placement: .modalHeader(leadingButton: leadingButton),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: onDismiss
        )
    }
}
