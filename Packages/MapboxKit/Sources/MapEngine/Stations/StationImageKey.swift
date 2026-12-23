import Foundation
import OnsarjDomain

/// Haritaya eklenen istasyon görsellerinin adları. Ad, görseli yeniden çizmek için gereken her şeyi taşır;
/// harita eksik bir görsel istediğinde (`StationImageFactory`) addan çözülür.
///
/// Pin, ağ kimliği ve logo adresiyle anahtarlanır: backend bir ağın logosunu değiştirirse yeni adres yeni görsel olur,
/// eski logo yanlışlıkla kullanılmaz. Ağı ya da logosu olmayan pin şimşekle çizilir ve tek görseli paylaşır.
enum StationImageKey: Hashable {
    case pin(network: ChargingNetwork.ID?, logo: URL?, availability: StationAvailability, isSelected: Bool)
    case cluster(label: String)

    private static let pinPrefix = "onsarj-pin"
    /// Küme görsel adlarının ön eki; küme katmanı adı bu ön ek ve sayı yazısıyla kurar.
    static let clusterPrefix = "onsarj-cluster."
    private static let separator: Character = "|"

    /// İstasyonun pini.
    static func pin(for station: Station, isSelected: Bool) -> StationImageKey {
        let logo = station.network?.logoURL
        return .pin(
            network: logo == nil ? nil : station.network?.id, logo: logo, availability: station.availability,
            isSelected: isSelected)
    }

    var name: String {
        switch self {
        case .pin(let network, let logo, let availability, let isSelected):
            [
                Self.pinPrefix, network?.rawValue ?? "", logo?.absoluteString ?? "", availability.rawValue,
                isSelected ? "1" : "0",
            ]
            .joined(separator: String(Self.separator))
        case .cluster(let label):
            Self.clusterPrefix + label
        }
    }

    init?(name: String) {
        if name.hasPrefix(Self.clusterPrefix) {
            self = .cluster(label: String(name.dropFirst(Self.clusterPrefix.count)))
            return
        }
        let parts = name.split(separator: Self.separator, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 5, parts[0] == Self.pinPrefix,
            let availability = StationAvailability(rawValue: parts[3])
        else { return nil }
        self = .pin(
            network: parts[1].isEmpty ? nil : ChargingNetwork.ID(parts[1]), logo: URL(string: parts[2]),
            availability: availability, isSelected: parts[4] == "1")
    }

    /// Pinin logo adresi; küme ve logosuz pinde `nil`.
    var logo: URL? {
        if case .pin(_, let logo, _, _) = self { logo } else { nil }
    }
}
