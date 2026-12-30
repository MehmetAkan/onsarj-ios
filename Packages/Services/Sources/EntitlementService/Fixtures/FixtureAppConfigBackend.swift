#if DEBUG
import Networking

/// `-onsarjBackend fixture` için `GET /app-config` (K-23), sözleşmedeki `AppConfig` şemasında.
public enum FixtureAppConfigBackend {
    /// Fixture kipinde son bilinen değerin `UserDefaults` suite'i; gerçek değerle karışmaz.
    public static let suiteName = "onsarj.fixture.appConfig"

    public static let routes: [FixtureTransport.Route] = [
        .init(.get, "/app-config") { _ in .json(200, appConfigJSON) }
    ]

    /// Şema: `AppConfig`. Yasal belgeler rıza akışını denemek içindir: adresler gerçek metin değildir (gerçek backend
    /// bugün boş liste döner). Sürüm `FixtureAuthBackend`'in kayıtlı hesaplarının kabul ettiği sürümle aynıdır.
    static let appConfigJSON = """
        {
          "api_version": "v1",
          "country_codes": ["TR"],
          "energy_model_version": "fixture",
          "connector_types": ["type1", "type2", "ccs1", "ccs2", "chademo", "nacs"],
          "place_categories": ["restaurant", "cafe", "mosque", "market", "pharmacy", "atm", "hotel", "fuel"],
          "planning": {
            "default_min_soc_fraction": 0.1,
            "default_max_charge_soc_fraction": 0.8,
            "max_via_points": 5
          },
          "notifications": { "push_enabled": false, "kinds": [] },
          "limits": { "max_vehicles": 10, "max_profiles": 10 },
          "features": { "charge_feedback": true, "last_charged": true, "recent_reports": true },
          "legal_documents": [
            { "kind": "terms", "version": "2026-11", "url": "https://example.com/onsarj/terms" },
            { "kind": "privacy", "version": "2026-11", "url": "https://example.com/onsarj/privacy" },
            { "kind": "marketing", "version": "2026-11", "url": "https://example.com/onsarj/marketing" }
          ]
        }
        """
}
#endif
