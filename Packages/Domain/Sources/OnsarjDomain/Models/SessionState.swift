/// Uygulamanın oturum durumu.
///
/// Uygulama açılışta saklı oturumu kullanır, yoksa misafir oturumu açar (`POST /auth/guest`). Misafir açılamadıysa
/// durum `none` kalır; ağa bağlı işlemler hata gösterir ve sonraki açılışta yeniden denenir.
public enum SessionState: Sendable, Equatable {
    /// Oturum yok.
    case none
    /// Misafir hesabı (telefon numarası yok).
    case guest(UserAccount.ID)
    /// Telefonla doğrulanmış hesap.
    case registered(UserAccount.ID)
}
