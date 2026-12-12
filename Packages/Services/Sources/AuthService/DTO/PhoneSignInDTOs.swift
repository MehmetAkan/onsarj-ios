/// `POST /auth/otp/start` istek gövdesi (belgede adsız şema).
struct OtpStartRequestDTO: Encodable, Sendable {
    /// E.164.
    let phone: String

    enum CodingKeys: String, CodingKey {
        case phone
    }
}

/// Şema: `OtpChallenge`.
struct OtpChallengeDTO: Decodable, Sendable {
    let challengeID: String
    let expiresInS: Int
    let resendAfterS: Int

    enum CodingKeys: String, CodingKey {
        case challengeID = "challenge_id"
        case expiresInS = "expires_in_s"
        case resendAfterS = "resend_after_s"
    }
}

/// `POST /auth/otp/verify` istek gövdesi (belgede adsız şema).
struct OtpVerifyRequestDTO: Encodable, Sendable {
    let challengeID: String
    let code: String

    enum CodingKeys: String, CodingKey {
        case challengeID = "challenge_id"
        case code
    }
}

/// `PATCH /me` istek gövdesi (belgede adsız şema). Yalnızca ad gönderilir; tanınmayan alan sunucuda
/// `400 invalid_json` olur.
struct UpdateMeRequestDTO: Encodable, Sendable {
    let fullName: String

    enum CodingKeys: String, CodingKey {
        case fullName = "full_name"
    }
}
