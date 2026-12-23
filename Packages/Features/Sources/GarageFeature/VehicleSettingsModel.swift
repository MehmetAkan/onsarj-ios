import Foundation
import Observation
import OnsarjDomain

/// Araç ayarları, sürüş profilleri ve profil formunun paylaştığı durum.
///
/// Araç kimliğiyle başlar ve aracı depodan okur. Her yazma işleminden dönen `Vehicle` ile durumu
/// günceller. Çip ve boya seçimleri **anında** kaydedilir: ekran seçimi hemen gösterir; yazma başarısız
/// olursa eski değere döner ve "Değişiklik kaydedilemedi" bildirilir. Konnektörler salt okunurdur (sözleşmede
/// güncelleme alanı yok). Profil kaydının alan hataları (aynı ad, aralık dışı değer) formda alanın altında
/// gösterilir (`profileFieldError`); sınır ve standart profil hataları kendi metniyle bildirilir.
@MainActor
@Observable
final class VehicleSettingsModel {
    enum Phase: Equatable {
        case loading
        case loaded
        /// Araç bulunamadı veya okunamadı.
        case failed
    }

    /// Backend'in reddettiği profil alanı; formda alanın altında gösterilir.
    enum ProfileFieldError: Equatable {
        /// Aynı adlı profil var (`409 duplicate_profile_name`).
        case nameTaken
        case name
        case consumption
        case maxSpeed
    }

    private(set) var phase = Phase.loading
    private(set) var vehicle: Vehicle?
    private(set) var notice: GarageNotice?
    /// Son profil kaydının alan hatası; form değişince temizlenir.
    private(set) var profileFieldError: ProfileFieldError?
    /// Değer modalının son kaydında backend'in reddettiği alan (`422 error.fields`); modal açık kalır ve hata
    /// satırında gösterilir, metin değişince temizlenir.
    private(set) var valueFieldError: VehicleRepositoryError.Field?

    /// Kaydı süren anlık seçimler; ekran bunları gösterir.
    private var pendingProfileID: DrivingProfile.ID?
    private var pendingColorHex: String?

    @ObservationIgnored private let repository: any VehicleRepository
    @ObservationIgnored private let limits: GarageLimits
    @ObservationIgnored let vehicleID: Vehicle.ID

    init(repository: any VehicleRepository, vehicleID: Vehicle.ID, limits: GarageLimits) {
        self.repository = repository
        self.vehicleID = vehicleID
        self.limits = limits
    }

    func load() async {
        phase = .loading
        do {
            vehicle = try await repository.vehicles().first { $0.id == vehicleID }
            phase = vehicle == nil ? .failed : .loaded
        } catch {
            phase = .failed
        }
    }

    // MARK: - Gösterilen değerler

    var activeProfileID: DrivingProfile.ID? {
        pendingProfileID ?? vehicle?.activeProfileID
    }

    var colorHex: String? {
        pendingColorHex ?? vehicle?.colorHex
    }

    func dismissNotice() {
        notice = nil
    }

    func clearProfileFieldError() {
        profileFieldError = nil
    }

    func clearValueFieldError() {
        valueFieldError = nil
    }

    // MARK: - Anında kaydedilenler

    func selectProfile(_ id: DrivingProfile.ID) async {
        guard id != activeProfileID else { return }
        pendingProfileID = id
        await write { try await $0.setActiveProfile(id, for: $1) }
        pendingProfileID = nil
    }

    func selectPaint(_ paint: VehiclePaint) async {
        guard VehiclePaint(hex: colorHex ?? "") != paint else { return }
        pendingColorHex = paint.hex
        await write { try await $0.updateVehicle($1, VehicleUpdate(colorHex: paint.hex)) }
        pendingColorHex = nil
    }

    // MARK: - Kaydet ile kaydedilenler

    /// Değer modalının sonucunu kaydeder. Başarılıysa `true`. Backend alanı reddederse (`invalidValue`)
    /// `valueFieldError` dolar ve modal açık kalmalıdır; diğer hatalar bildirime gider.
    func save(_ target: ValueEditTarget, editor: ValueEditor) async -> Bool {
        guard editor.canSave, let vehicle else { return false }
        valueFieldError = nil
        do {
            guard let saved = try await persist(target, editor: editor, profile: vehicle.activeProfile) else {
                return false
            }
            self.vehicle = saved
            return true
        } catch VehicleRepositoryError.invalidValue(let field) {
            valueFieldError = field
            return false
        } catch {
            notice = await limits.notice(for: error, fallback: .saveFailed)
            return false
        }
    }

    /// Değeri depoya yazar ve dönen aracı verir; editördeki değer ayrıştırılamıyorsa `nil`.
    private func persist(
        _ target: ValueEditTarget, editor: ValueEditor, profile: DrivingProfile
    ) async throws -> Vehicle? {
        switch target {
        case .consumption:
            guard let value = editor.decimalValue else { return nil }
            return try await repository.saveProfile(profile.draft(consumption: value), for: vehicleID)
        case .maxSpeed:
            guard let value = editor.integerValue else { return nil }
            return try await repository.saveProfile(profile.draft(maxSpeed: value), for: vehicleID)
        case .batteryDegradation:
            guard let value = editor.integerValue else { return nil }
            return try await repository.updateVehicle(vehicleID, VehicleUpdate(batteryHealthPercent: 100 - value))
        case .nickname:
            return try await repository.updateVehicle(vehicleID, VehicleUpdate(nickname: editor.trimmed))
        }
    }

    /// Profil formunun kaydı. Başarılıysa `true`. Alan hatası `profileFieldError`'a (formda alanın altında),
    /// diğer hatalar bildirime gider.
    func saveProfile(_ draft: DrivingProfileDraft) async -> Bool {
        profileFieldError = nil
        do {
            vehicle = try await repository.saveProfile(draft, for: vehicleID)
            return true
        } catch {
            if let field = Self.profileFieldError(for: error) {
                profileFieldError = field
            } else {
                notice = await limits.notice(for: error, fallback: .saveFailed)
            }
            return false
        }
    }

    private static func profileFieldError(for error: any Error) -> ProfileFieldError? {
        switch error as? VehicleRepositoryError {
        case .duplicateProfileName: .nameTaken
        case .invalidValue(.profileName): .name
        case .invalidValue(.consumption): .consumption
        case .invalidValue(.maxSpeed): .maxSpeed
        default: nil
        }
    }

    @discardableResult
    func deleteProfile(_ id: DrivingProfile.ID) async -> Bool {
        await write { try await $0.deleteProfile(id, for: $1) }
    }

    /// Aracı siler. Başarılıysa `true`; ekran modalı kapatır.
    func deleteVehicle() async -> Bool {
        do {
            try await repository.deleteVehicle(vehicleID)
            return true
        } catch {
            notice = await limits.notice(for: error, fallback: .saveFailed)
            return false
        }
    }

    /// Yazma işlemini çalıştırır, dönen araçla durumu günceller; hata olursa bildirir.
    @discardableResult
    private func write(
        _ operation: (any VehicleRepository, Vehicle.ID) async throws -> Vehicle
    ) async -> Bool {
        do {
            vehicle = try await operation(repository, vehicleID)
            return true
        } catch {
            notice = await limits.notice(for: error, fallback: .saveFailed)
            return false
        }
    }
}

extension DrivingProfile {
    /// Profilin değerleriyle taslak; verilen alanlar değişir.
    func draft(consumption: Double? = nil, maxSpeed: Int? = nil) -> DrivingProfileDraft {
        DrivingProfileDraft(
            id: id,
            name: name,
            consumptionKwhPer100Km: consumption ?? consumptionKwhPer100Km,
            maxSpeedKmh: maxSpeed ?? maxSpeedKmh
        )
    }
}
