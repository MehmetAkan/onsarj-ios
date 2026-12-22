import SwiftUI

/// Boş ve bilgi hallerinde kullanılan illüstrasyonlara erişim noktası.
///
/// Görseller `DesignSystem` modülünün kaynaklarında durur. Özellik modülleri görsele adıyla ve
/// paket bilgisiyle değil, bu tip üzerinden erişir (`BrandAsset` ile aynı düzen).
public enum Illustration {

    /// Genel araç görseli. Fixture aracının görseli olarak kullanılır (`FixtureImageExporter`).
    public static var vehicleEmptyState: Image { Image("vehicle-empty-state", bundle: .module) }

    /// Örtülü araç: kullanıcının hiç aracı yokken araç eklemeye çağıran kartın görseli. Saydam zeminli, açık ve koyu
    /// temada aynı görsel kullanılır; doğal ölçüsü 280 × 109 pt.
    public static var addVehiclePrompt: Image { Image("vehicle-add-prompt", bundle: .module) }
}
