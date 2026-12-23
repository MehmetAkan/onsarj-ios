/// Oturumun güvenli depoda (Keychain) saklanması.
public protocol SessionStoring: Sendable {
    /// Saklı oturum; yoksa ya da okunamıyorsa `nil`.
    func load() -> StoredSession?
    func save(_ session: StoredSession) throws
    func clear() throws
}
