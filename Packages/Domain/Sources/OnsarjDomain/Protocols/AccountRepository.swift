/// Oturum açmış kullanıcının hesabının kaynağı.
///
/// Yazma işlemleri değişmiş hesabın tamamını döner; ekran durumunu bununla günceller. Hatalar
/// `AccountRepositoryError`'dır; ağ hataları ayrıca fırlatılabilir.
public protocol AccountRepository: Sendable {
    /// Hesap bilgileri.
    func account() async throws -> UserAccount

    /// Ad soyadı değiştirir. Baştaki ve sondaki boşluklar kırpılır.
    func updateName(_ fullName: String) async throws -> UserAccount

    /// E-postayı değiştirir; `nil` e-postayı kaldırır.
    func updateEmail(_ email: String?) async throws -> UserAccount

    /// Oturumu kapatır.
    func signOut() async throws

    /// Hesabı ve hesaba bağlı tüm verileri (araçlar, tercihler) kalıcı olarak siler; oturum da kapanır.
    func deleteAccount() async throws
}
