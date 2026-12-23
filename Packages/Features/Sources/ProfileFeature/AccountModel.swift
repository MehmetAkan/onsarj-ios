import Foundation
import Observation
import OnsarjDomain

/// Hesabın durumu: Ayarlar listesinin alt bilgisi (destek kimliği), Hesap sayfası ve hesap silme sayfası aynı örneği
/// paylaşır.
@MainActor
@Observable
final class AccountModel {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed
    }

    /// Kullanıcıya kırmızı bildirimle (`StatusToast`) gösterilen başarısız işlem. Her başarısızlığın kimliği yenidir;
    /// aynı hata art arda da gösterilir.
    struct Failure: Equatable, Identifiable {
        enum Kind: Equatable {
            case save
            case signOut
            case delete
        }

        let id = UUID()
        let kind: Kind
    }

    private(set) var phase = Phase.loading
    private(set) var account: UserAccount?
    /// Gösterilen hata bildirimi; kapanınca `nil`.
    private(set) var failure: Failure?
    /// Çıkış veya silme isteği sürüyor.
    private(set) var isEndingSession = false

    private let repository: any AccountRepository

    init(repository: any AccountRepository) {
        self.repository = repository
    }

    /// Hesapta e-posta alanı var mı; yoksa e-posta satırı gösterilmez.
    var supportsEmail: Bool {
        repository.supportsEmail
    }

    func load() async {
        if account == nil { phase = .loading }
        do {
            account = try await repository.account()
            phase = .loaded
        } catch {
            if account == nil { phase = .failed }
        }
    }

    /// Alanı kaydeder. Başarılıysa `true`; değilse uyarı gösterilir.
    @discardableResult
    func save(_ field: AccountField, value: String) async -> Bool {
        await save {
            switch field {
            case .email: try await $0.updateEmail(value.isEmpty ? nil : value)
            }
        }
    }

    /// Ad ve soyadı ayrı ayrı kaydeder. Başarılıysa `true`; değilse uyarı gösterilir.
    @discardableResult
    func saveName(_ name: PersonName) async -> Bool {
        await save { try await $0.updateName(name) }
    }

    private func save(_ request: (any AccountRepository) async throws -> UserAccount) async -> Bool {
        do {
            account = try await request(repository)
            return true
        } catch {
            failure = Failure(kind: .save)
            return false
        }
    }

    /// Oturumu kapatır. Başarılıysa `true`; değilse uyarı gösterilir.
    func signOut() async -> Bool {
        await endSession(.signOut) { try await $0.signOut() }
    }

    /// Hesabı siler. Başarılıysa `true`; değilse uyarı gösterilir.
    func deleteAccount() async -> Bool {
        await endSession(.delete) { try await $0.deleteAccount() }
    }

    func dismissFailure() {
        failure = nil
    }

    private func endSession(
        _ failureKind: Failure.Kind,
        _ request: (any AccountRepository) async throws -> Void
    ) async -> Bool {
        guard !isEndingSession else { return false }
        isEndingSession = true
        defer { isEndingSession = false }
        do {
            try await request(repository)
            return true
        } catch {
            failure = Failure(kind: failureKind)
            return false
        }
    }
}
