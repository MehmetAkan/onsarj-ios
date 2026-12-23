#if DEBUG
import Foundation
import OnsarjDomain

/// Önizlemelerin rıza kaynakları: üç yasal belgeli yapılandırma ve her kaydı kabul eden depo.
enum PreviewConsentSources {
    static let documents: [LegalDocument] = ConsentKind.allCases.compactMap(document)

    private static func document(_ kind: ConsentKind) -> LegalDocument? {
        guard let url = URL(string: "https://example.com/\(kind.rawValue)") else { return nil }
        return LegalDocument(kind: kind, version: "2026-11", url: url)
    }

    static let services = ConsentServices(appConfig: AppConfigSource(), repository: Repository())

    private struct AppConfigSource: AppConfigProviding {
        func currentConfig() async -> AppConfig? {
            AppConfig(
                features: [:], limits: [:],
                planning: AppConfig.Planning(
                    defaultMinSOCFraction: 0.1, defaultMaxChargeSOCFraction: 0.8, maxViaPoints: 5),
                connectorTypes: [], placeCategories: [], legalDocuments: documents)
        }

        func refresh() async {}
    }

    struct Repository: ConsentRepository {
        func consents() async throws -> [Consent] { [] }

        func record(_ document: LegalDocument, accepted: Bool) async throws -> Consent {
            Consent(kind: document.kind, version: document.version, accepted: accepted, recordedAt: .now)
        }
    }
}
#endif
