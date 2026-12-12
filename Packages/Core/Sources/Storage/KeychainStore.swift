import Foundation
import Security

/// Keychain'de genel parola (`kSecClassGenericPassword`) kayıtları: bir servis adı altında hesap adına göre veri.
///
/// Kayıtlar `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` ile yazılır: cihaz açıldıktan sonra arka planda da
/// okunabilir (navigasyon sırasında token yenileme), yedeğe ve başka cihaza geçmez. Token'lar uygulamada yalnızca
/// buraya yazılır (CLAUDE.md 7).
///
/// Testler kendi servis adını verir; uygulamanın kayıtlarına dokunmaz. Mac'teki `swift test` eski dosya tabanlı
/// Keychain'i kullanır; orada erişilebilirlik özniteliği yoktur. Öznitelik simülatörde uygulamanın yazdığı kayıtta
/// doğrulanır (PROGRESS.md Adım 60).
public struct KeychainStore: Sendable {
    private let service: String

    public init(service: String) {
        self.service = service
    }

    /// Hesabın verisi; kayıt yoksa `nil`.
    public func data(for account: String) throws(KeychainError) -> Data? {
        var query = baseQuery(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data else { throw KeychainError(status: errSecDecode) }
            return data
        case errSecItemNotFound:
            return nil
        default:
            throw KeychainError(status: status)
        }
    }

    /// Hesabın verisini yazar; kayıt varsa günceller.
    public func set(_ data: Data, for account: String) throws(KeychainError) {
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let updateStatus = SecItemUpdate(baseQuery(account) as CFDictionary, attributes as CFDictionary)
        switch updateStatus {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            let addStatus = SecItemAdd(baseQuery(account).merging(attributes) { $1 } as CFDictionary, nil)
            guard addStatus == errSecSuccess else { throw KeychainError(status: addStatus) }
        default:
            throw KeychainError(status: updateStatus)
        }
    }

    /// Hesabın kaydını siler; kayıt yoksa bir şey yapmaz.
    public func remove(_ account: String) throws(KeychainError) {
        let status = SecItemDelete(baseQuery(account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }

    private func baseQuery(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}

/// Keychain işleminin hatası; `status` `Security` çerçevesinin `OSStatus` kodudur.
public struct KeychainError: Error, Equatable, Sendable {
    public let status: OSStatus
}
