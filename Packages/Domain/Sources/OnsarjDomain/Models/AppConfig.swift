/// Açılış yapılandırması (`GET /app-config`, K-14): özellik bayrakları, sınırlar ve planlama varsayılanları.
///
/// Yalnızca uygulamanın kullandığı alanlar taşınır. Kapalı özelliğin arayüzü gösterilmez.
public struct AppConfig: Sendable, Equatable {
    /// Planlama varsayılanları.
    public struct Planning: Sendable, Equatable {
        /// Varışta ve duraklarda kalması gereken en düşük şarj (0–1).
        public let defaultMinSOCFraction: Double
        /// Duraklarda en çok doldurulacak şarj (0–1).
        public let defaultMaxChargeSOCFraction: Double
        /// Bir planda en çok ara nokta.
        public let maxViaPoints: Int

        public init(defaultMinSOCFraction: Double, defaultMaxChargeSOCFraction: Double, maxViaPoints: Int) {
            self.defaultMinSOCFraction = defaultMinSOCFraction
            self.defaultMaxChargeSOCFraction = defaultMaxChargeSOCFraction
            self.maxViaPoints = maxViaPoints
        }
    }

    /// Özellik anahtarı → açık mı. Anahtar listesi backend belgesinde henüz yok (`Docs/Backend/api-inceleme.md`).
    public let features: [String: Bool]
    /// Sınır anahtarı → değer.
    public let limits: [String: Int]
    public let planning: Planning
    /// Desteklenen soket türleri; tanınmayan değerler atlanır.
    public let connectorTypes: [ConnectorType]
    /// Desteklenen yer kategorileri; tanınmayan değerler atlanır.
    public let placeCategories: [PlaceCategory]
    /// Yasal belgelerin güncel sürümleri (B-24). Boşsa rıza ekranları gösterilmez.
    public let legalDocuments: [LegalDocument]

    public init(
        features: [String: Bool],
        limits: [String: Int],
        planning: Planning,
        connectorTypes: [ConnectorType],
        placeCategories: [PlaceCategory],
        legalDocuments: [LegalDocument] = []
    ) {
        self.features = features
        self.limits = limits
        self.planning = planning
        self.connectorTypes = connectorTypes
        self.placeCategories = placeCategories
        self.legalDocuments = legalDocuments
    }

    /// Türün güncel belgesi; yapılandırmada yoksa `nil`.
    public func legalDocument(_ kind: ConsentKind) -> LegalDocument? {
        legalDocuments.first { $0.kind == kind }
    }

    /// Özellik açık mı. Yapılandırmada anahtar yoksa **kapalı** sayılır: backend eksik anahtarın anlamını yazana kadar
    /// proje sahibinin varsayımı (`Docs/Backend/api-inceleme.md` soru 9). Kapalı özelliğin arayüzü gösterilmez (K-14).
    public func isEnabled(_ feature: String) -> Bool {
        features[feature] ?? false
    }
}
