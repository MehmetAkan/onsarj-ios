/// Telefon numarasıyla kayıt ve giriş: kod gönderilir, kod doğrulanınca oturum kayıtlı hesaba geçer.
///
/// Doğrulama misafir oturumunun token'ıyla yapılır; numara yeniyse misafirin kayıtları hesaba taşınır. Başarılı
/// doğrulamadan sonra yeni token çifti oturuma yazılır. Hatalar `PhoneSignInError`.
public protocol PhoneSignIn: Sendable {
    /// Numaraya kod gönderir (E.164: "+905321234567"). Tekrar göndermek için de çağrılır; her çağrı yeni bir oturum
    /// döner.
    func start(phoneNumber: String) async throws(PhoneSignInError) -> OtpChallenge

    /// Kodu doğrular ve oturumu açar.
    func verify(_ challenge: OtpChallenge, code: String) async throws(PhoneSignInError) -> PhoneSignInResult
}
