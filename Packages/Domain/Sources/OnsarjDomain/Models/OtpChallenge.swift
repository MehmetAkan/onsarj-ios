/// Telefona gönderilen doğrulama kodunun oturumu (`POST /auth/otp/start`, şema `OtpChallenge`). Yalnızca bellekte
/// tutulur.
public struct OtpChallenge: Sendable, Equatable {
    /// Kodun doğrulanmasında gönderilen kimlik.
    public let id: String
    /// Kodun geçerlilik süresi, saniye.
    public let expiresIn: Int
    /// Yeni kod istenebilmesi için beklenecek süre, saniye.
    public let resendAfter: Int

    public init(id: String, expiresIn: Int, resendAfter: Int) {
        self.id = id
        self.expiresIn = expiresIn
        self.resendAfter = resendAfter
    }
}

/// Kodun doğrulanmasının sonucu; oturum artık kayıtlıdır.
public struct PhoneSignInResult: Sendable, Equatable {
    /// Hesap bu doğrulamayla oluşturuldu (`is_new_user`).
    public let isNewUser: Bool
    /// Ad adımı gösterilmeli: yeni hesap ya da hesabın adı yok.
    public let needsName: Bool

    public init(isNewUser: Bool, needsName: Bool) {
        self.isNewUser = isNewUser
        self.needsName = needsName
    }
}

/// Telefonla giriş hataları. Backend'in hata yanıtları bunlara eşlenir; ekran kendi metnini seçer.
public enum PhoneSignInError: Error, Sendable, Equatable {
    /// Numara geçersiz (`422`).
    case invalidPhoneNumber
    /// Kod hatalı, süresi dolmuş ya da deneme hakkı bitmiş (`400 invalid_code`).
    case invalidCode
    /// Çok sık istendi (`429`); `retryAfter` saniye sonra yeniden denenebilir (başlık yoksa `nil`).
    case rateLimited(retryAfter: Int?)
    /// SMS gönderilemiyor (`503 sms_unavailable`).
    case smsUnavailable
    /// Bağlantı yok ya da zaman aşımı.
    case offline
    /// Diğer sunucu hataları.
    case unavailable
}
