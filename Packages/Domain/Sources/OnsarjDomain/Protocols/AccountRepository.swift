/// Oturum açmış kullanıcının hesabının kaynağı.
///
/// Yazma işlemleri değişmiş hesabın tamamını döner; ekran durumunu bununla günceller. Hatalar
/// `AccountRepositoryError`'dır; ağ hataları ayrıca fırlatılabilir.
public protocol AccountRepository: Sendable {
    /// Hesapta e-posta alanı var mı. Sözleşmede (`User`) e-posta yokken `false`: e-posta satırı gösterilmez ve
    /// `updateEmail` çağrılmaz. Backend alanı eklediğinde yalnızca depo değişir.
    var supportsEmail: Bool { get }

    /// Hesap bilgileri.
    func account() async throws -> UserAccount

    /// Ad ve soyadı ayrı ayrı kaydeder; baştaki ve sondaki boşluklar kırpılır. Geçersiz ad
    /// (`PersonName.normalized` `nil`) `AccountRepositoryError.invalidName` fırlatır.
    func updateName(_ name: PersonName) async throws -> UserAccount

    /// E-postayı değiştirir; `nil` e-postayı kaldırır. Yalnızca `supportsEmail` ise çağrılır.
    func updateEmail(_ email: String?) async throws -> UserAccount

    /// Oturumu kapatır; ardından yeni misafir oturumu açılır.
    func signOut() async throws

    /// Hesabı ve hesaba bağlı tüm verileri (araçlar, tercihler) kalıcı olarak siler; oturum da kapanır ve yeni misafir
    /// oturumu açılır.
    func deleteAccount() async throws
}
