import Foundation

/// Bir API isteğinin hatası. `APIClient` yalnızca bu tipi fırlatır (görevin iptali hariç: `CancellationError`).
///
/// Sunucunun döndüğü hata `server` durumundadır ve sözleşmedeki `Error` şemasını taşır; bağlantı yokluğu, zaman
/// aşımı ve çözülemeyen yanıt ayrı durumlardır. Ekran bu tipi doğrudan göstermez: her özellik kendi hata tipine
/// çevirir (CLAUDE.md 6.3).
public enum APIError: Error, Sendable, Equatable {
    /// Backend adresi yapılandırılmamış ya da geçersiz (`APIConfiguration`).
    case configurationMissing
    /// İnternet bağlantısı yok ya da bağlantı koptu.
    case offline
    /// İstek `APIClient.requestTimeout` içinde yanıtlanmadı.
    case timedOut
    /// Sunucu sözleşmedeki `Error` şemasıyla hata döndü.
    case server(APIServerError)
    /// Yanıt beklenen biçimde değil (gövde çözülemedi ya da hata gövdesi `Error` şemasında değil).
    case undecodable(httpStatus: Int, requestID: String?)
    /// Diğer taşıma hataları (`URLError.Code` ham değeri); ör. sertifika hatası.
    case transport(code: Int)

    /// Destek için istek kimliği; sunucuya ulaşılmadıysa `nil`.
    public var requestID: String? {
        switch self {
        case .server(let error): error.requestID
        case .undecodable(_, let requestID): requestID
        case .configurationMissing, .offline, .timedOut, .transport: nil
        }
    }

    /// Günlük için kısa özet: durum, kod ve istek kimliği. Sunucu mesajı ve gövde yazılmaz.
    public var logSummary: String {
        switch self {
        case .configurationMissing: "yapılandırma eksik"
        case .offline: "bağlantı yok"
        case .timedOut: "zaman aşımı"
        case .server(let error): "\(error.httpStatus) \(error.code.rawValue) · \(error.requestID ?? "X-Request-ID yok")"
        case .undecodable(let status, let requestID): "\(status) çözülemedi · \(requestID ?? "X-Request-ID yok")"
        case .transport(let code): "taşıma hatası \(code)"
        }
    }
}

/// Sunucunun hata yanıtı: sözleşmedeki `Error` şeması, HTTP durumu ve başlıklar.
public struct APIServerError: Sendable, Equatable {
    /// Makinenin okuduğu kararlı kod; tanınmayan kod da korunur.
    public let code: APIErrorCode
    /// Sunucunun yedek açıklaması; kullanıcıya gösterilmez (metin String Catalog'dan gelir).
    public let message: String
    /// Doğrulama hatalarında alan adı → sebep; diğerlerinde boş.
    public let fields: [String: String]
    /// `X-Request-ID` başlığı; yoksa gövdedeki `request_id`.
    public let requestID: String?
    public let httpStatus: Int
    /// `Retry-After` başlığı (saniye); yoksa `nil`.
    public let retryAfter: Duration?

    public init(
        code: APIErrorCode,
        message: String,
        fields: [String: String],
        requestID: String?,
        httpStatus: Int,
        retryAfter: Duration?
    ) {
        self.code = code
        self.message = message
        self.fields = fields
        self.requestID = requestID
        self.httpStatus = httpStatus
        self.retryAfter = retryAfter
    }
}

/// Sözleşmedeki hata kodu (`error.code`). Açık uçludur: sunucu yeni kod ekleyebilir, tanınmayan kod da taşınır.
public struct APIErrorCode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// Token yok.
    public static let unauthenticated = APIErrorCode(rawValue: "unauthenticated")
    /// Access token geçersiz ya da süresi dolmuş; yenileme denenir.
    public static let invalidToken = APIErrorCode(rawValue: "invalid_token")
    /// Refresh token reddedildi; oturum bitti.
    public static let invalidRefreshToken = APIErrorCode(rawValue: "invalid_refresh_token")
    /// İstek sınırı aşıldı; `retryAfter` sonra yeniden denenebilir.
    public static let rateLimited = APIErrorCode(rawValue: "rate_limited")
    /// Doğrulama hatası; `fields` hatalı alanları taşır.
    public static let validationFailed = APIErrorCode(rawValue: "validation_failed")
    /// İşlem kayıtlı hesap ister; misafir oturumu yetmez (`403`).
    public static let registrationRequired = APIErrorCode(rawValue: "registration_required")
    /// Doğrulama kodu hatalı, süresi dolmuş ya da deneme hakkı bitmiş (`400`).
    public static let invalidCode = APIErrorCode(rawValue: "invalid_code")
    /// SMS gönderilemiyor (`503`).
    public static let smsUnavailable = APIErrorCode(rawValue: "sms_unavailable")
}

extension APIError {
    /// Bağlantı sorunu: istek sunucuya ulaşmadı ya da yanıt gelmedi.
    public var isConnectionProblem: Bool {
        switch self {
        case .offline, .timedOut, .transport: true
        case .configurationMissing, .server, .undecodable: false
        }
    }
}
