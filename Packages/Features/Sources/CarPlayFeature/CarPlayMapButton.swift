import DesignSystem

/// Araç ekranındaki harita düğmeleri. Apple en çok dört düğmeye izin verir ve kaydırmayı destekleyen uygulamada
/// kaydırma kipine giren düğme zorunludur (CarPlay Developer Guide, "Map template").
public enum CarPlayMapButton: CaseIterable, Sendable {
    case recenter
    case zoomIn
    case zoomOut
    case pan

    /// Kaydırma kipinde görünen düğmeler; kipten çıkış gezinme çubuğundaki "Bitti" ile yapılır.
    public static let panningButtons: [CarPlayMapButton] = [.zoomIn, .zoomOut]

    public var icon: AppIcon {
        switch self {
        case .recenter: .recenter
        case .zoomIn: .zoomIn
        case .zoomOut: .zoomOut
        case .pan: .panMap
        }
    }
}
