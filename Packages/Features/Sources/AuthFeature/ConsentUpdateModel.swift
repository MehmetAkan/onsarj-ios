import Foundation
import Observation
import OnsarjDomain

/// "Şartlar güncellendi" onayının durumu: kabul edilmesi gereken belgeler ve kaydetme.
@MainActor
@Observable
final class ConsentUpdateModel {
    let documents: [LegalDocument]
    /// Başarısız işlem; üstte hata bildirimi gösterilir.
    struct Failure: Equatable {
        enum Kind: Equatable {
            case accept
            case signOut
        }

        let kind: Kind
        let id = UUID()
    }

    /// Kabul ya da çıkış sürüyor.
    private(set) var isSaving = false
    /// Son başarısızlık; kapanınca `nil`.
    private(set) var failure: Failure?

    @ObservationIgnored private let repository: any ConsentRepository

    init(documents: [LegalDocument], repository: any ConsentRepository) {
        self.documents = documents
        self.repository = repository
    }

    /// Belgelerin hepsini kabul olarak kaydeder; başarılıysa `true`.
    func accept() async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            for document in documents {
                _ = try await repository.record(document, accepted: true)
            }
            failure = nil
            return true
        } catch {
            failure = Failure(kind: .accept)
            return false
        }
    }

    /// Kabul etmeden hesaptan çıkar; `signOut` başarısızsa (`false`) hata bildirimi gösterilir.
    func signOut(_ signOut: () async -> Bool) async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        if await !signOut() { failure = Failure(kind: .signOut) }
    }

    func dismissFailure() {
        failure = nil
    }
}
