import Networking
import OnsarjCore
import OnsarjDomain

/// Garaj ve profil uç noktalarının hatalarını `VehicleRepositoryError`'a çevirir.
///
/// Metin `error.code`'dan seçilir (sözleşme: `message` yalnızca yedek). Tanınmayan kod, bağlantı yokluğu ve diğer
/// hatalar olduğu gibi fırlatılır; ekran bunları "Değişiklik kaydedilemedi" olarak gösterir. Tanınmayan sunucu
/// hatasının kodu, `message` alanı ve `X-Request-ID`'si yalnızca günlüğe yazılır (gövde yazılmaz).
enum VehicleErrorMapper {
    static let garageFull = APIErrorCode(rawValue: "garage_full")
    static let profilesFull = APIErrorCode(rawValue: "profiles_full")
    static let duplicateProfileName = APIErrorCode(rawValue: "duplicate_profile_name")
    static let cannotDeleteStandardProfile = APIErrorCode(rawValue: "cannot_delete_standard_profile")

    /// `422` yanıtındaki `error.fields` anahtarları; ilk tanınan alan hataya taşınır.
    private static let fields: [(key: String, field: VehicleRepositoryError.Field)] = [
        ("name", .profileName),
        ("consumption_kwh_per_100km", .consumption),
        ("max_speed_kmh", .maxSpeed),
        ("battery_health_percent", .batteryHealth),
        ("color_hex", .colorHex),
        ("is_default", .isDefault),
    ]

    private static let log = Log(.vehicles)

    /// - Parameter notFound: `404`'ün bu uç noktadaki anlamı (araç ya da profil bulunamadı).
    static func map(_ error: any Error, notFound: VehicleRepositoryError) -> any Error {
        guard let apiError = error as? APIError else { return error }
        guard case .server(let server) = apiError else {
            log.notice("Araç isteği başarısız: \(apiError.logSummary).")
            return apiError
        }
        if let known = known(server, notFound: notFound) { return known }
        log.notice("Araç isteği başarısız: \(apiError.logSummary) · \(server.message)")
        return apiError
    }

    private static func known(_ server: APIServerError, notFound: VehicleRepositoryError) -> VehicleRepositoryError? {
        switch server.code {
        case garageFull: return .garageFull
        case profilesFull: return .profilesFull
        case duplicateProfileName: return .duplicateProfileName
        case cannotDeleteStandardProfile: return .cannotDeleteStandardProfile
        default: break
        }
        switch server.httpStatus {
        case 404: return notFound
        case 422: return invalidField(in: server.fields)
        default: return nil
        }
    }

    private static func invalidField(in fields: [String: String]) -> VehicleRepositoryError? {
        if fields["variant_id"] != nil { return .variantNotFound }
        return Self.fields.first { fields[$0.key] != nil }.map { .invalidValue($0.field) }
    }
}
