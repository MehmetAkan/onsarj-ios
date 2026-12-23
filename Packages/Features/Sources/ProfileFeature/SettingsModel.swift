import Observation
import OnsarjDomain

/// Ayarlar listesinin durumu: "Araç" satırının nereye gideceği.
///
/// Etkin araç, ana sayfadaki kartla aynı kuralla seçilir: varsayılan araç, yoksa ilk araç. Hiç araç yoksa satır
/// "Araç ekle" akışını açar.
@MainActor
@Observable
final class SettingsModel {
    /// Listenin üstündeki bildirim: araç okunamadı (tekrar deneme sunulur), araç eklendi, kimlik kopyalandı.
    private(set) var notice: SettingsNotice?

    private let vehicleRepository: any VehicleRepository
    private var resolvedVehicleDestination: SettingsDestination?

    init(vehicleRepository: any VehicleRepository) {
        self.vehicleRepository = vehicleRepository
    }

    /// Sayfa açılırken araç önceden okunur; satıra dokununca beklenmez. Hata burada gösterilmez.
    func load() async {
        resolvedVehicleDestination = try? await Self.destination(for: vehicleRepository.vehicles())
    }

    /// Araç eklendi veya silindi: önceden okunan hedef geçersizdir, yeniden okunur. Eklemede "Araç eklendi"
    /// bildirimi gösterilir.
    func vehiclesDidChange(_ change: SettingsVehicleChange) async {
        if change == .added {
            notice = SettingsNotice(kind: .vehicleAdded)
        }
        resolvedVehicleDestination = nil
        await load()
    }

    /// Destek kimliği panoya kopyalandı.
    func supportIDCopied() {
        notice = SettingsNotice(kind: .supportIDCopied)
    }

    func dismissNotice() {
        notice = nil
    }

    /// "Araç" satırının hedefi. Önceden okunmadıysa depodan okunur; okunamazsa `nil` döner ve "Araç bilgisi
    /// yüklenemedi" bildirimi gösterilir.
    func vehicleDestination() async -> SettingsDestination? {
        if let resolvedVehicleDestination { return resolvedVehicleDestination }
        do {
            let destination = Self.destination(for: try await vehicleRepository.vehicles())
            resolvedVehicleDestination = destination
            return destination
        } catch {
            notice = SettingsNotice(kind: .vehicleLoadFailed)
            return nil
        }
    }

    private static func destination(for vehicles: [Vehicle]) -> SettingsDestination {
        guard let active = vehicles.first(where: \.isDefault) ?? vehicles.first else { return .addVehicle }
        return .vehicleSettings(active.id)
    }
}
