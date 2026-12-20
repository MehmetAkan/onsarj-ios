import Foundation
import Observation
import OnsarjDomain

/// Gizlilik ve veri'deki pazarlama izni: kullanıcının güncel kaydı ve değiştirme.
///
/// Anahtar yalnızca yapılandırmada pazarlama belgesi varsa (B-24) ve kayıtlar okunabildiyse görünür. Değişiklik ekranda
/// hemen görünür ve kaydedilir; kaydedilemezse eski değere döner ve hata bildirimi gösterilir.
@MainActor
@Observable
final class MarketingConsentModel {
    /// Pazarlama belgesi; `nil` iken anahtar görünmez.
    private(set) var document: LegalDocument?
    private(set) var isOn = false
    private(set) var isSaving = false
    /// Kaydetme başarısız; her başarısızlıkta yeni kimlik, kapanınca `nil`.
    private(set) var failure: UUID?

    @ObservationIgnored private let appConfig: any AppConfigProviding
    @ObservationIgnored private let repository: any ConsentRepository

    init(appConfig: any AppConfigProviding, repository: any ConsentRepository) {
        self.appConfig = appConfig
        self.repository = repository
    }

    /// Belgeyi ve kaydı okur. Kayıt okunamazsa anahtar gizli kalır (bağlantı yokken yanlış değer gösterilmez).
    func load() async {
        guard let document = await appConfig.currentConfig()?.legalDocument(.marketing),
            let consents = try? await repository.consents()
        else { return }
        isOn = consents.first { $0.kind == .marketing }?.accepted ?? false
        self.document = document
    }

    func set(_ isOn: Bool) async {
        guard let document, !isSaving, isOn != self.isOn else { return }
        let previous = self.isOn
        self.isOn = isOn
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await repository.record(document, accepted: isOn)
        } catch {
            self.isOn = previous
            failure = UUID()
        }
    }

    func dismissFailure() {
        failure = nil
    }
}
