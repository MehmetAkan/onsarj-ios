import OnsarjDomain

/// Ayarlar'dan açılan, başka özelliklere ait sayfalar.
///
/// Ayarlar bu sayfaları tanımaz; yalnızca hangisinin istendiğini bilir. Görünümü uygulama katmanı üretir ve
/// Ayarlar'ın yığınına, o özelliğin yığınsız girişiyle yerleştirir (CLAUDE.md 5.3 notu).
public enum SettingsDestination: Sendable, Hashable {
    /// Etkin aracın ayarları.
    case vehicleSettings(Vehicle.ID)
    /// Araç yokken "Araç ekle" akışı (markalar).
    case addVehicle
    /// Şarj ağları.
    case chargingNetworks
    /// Plan seçenekleri.
    case planOptions
}
