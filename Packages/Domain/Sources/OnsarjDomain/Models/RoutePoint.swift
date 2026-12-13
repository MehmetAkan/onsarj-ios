import Foundation

/// Rota taslağındaki bir nokta: başlangıç, ara durak veya hedef.
///
/// Noktanın rolü (başlangıç, durak, hedef) taslaktaki sırasından gelir; nokta yalnızca ne olduğunu taşır.
public struct RoutePoint: Sendable, Hashable, Identifiable {
    /// Noktanın taslak içindeki kimliği. Aynı yer taslakta iki kez bulunabilir; kimlikler yine ayrıdır.
    public struct ID: Sendable, Hashable {
        public let rawValue: UUID

        public init(_ rawValue: UUID = UUID()) {
            self.rawValue = rawValue
        }
    }

    public enum Kind: Sendable, Hashable {
        /// Kullanıcının konumu. Koordinat taslakta tutulmaz; tahmin istenirken o anki konumla çözülür.
        case currentLocation
        /// Aramadan seçilen bir yer.
        case place(name: String, subtitle: String?, coordinate: GeoCoordinate)
        /// Bir şarj istasyonu.
        case station(Station)
    }

    public let id: ID
    public let kind: Kind

    public init(id: ID = ID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }

    /// Kullanıcının konumu mu.
    public var isCurrentLocation: Bool {
        kind == .currentLocation
    }

    /// Gösterilecek ad. Kullanıcının konumunun adı yerelleştirilmiş bir metindir ve Domain'de bulunmaz;
    /// o durumda `nil` döner, ekran kendi metnini gösterir.
    public var displayName: String? {
        switch kind {
        case .currentLocation: nil
        case .place(let name, _, _): name
        case .station(let station): station.name
        }
    }

    /// Adın altındaki ikincil satır: yerde alt başlık, istasyonda ağ adı (ağ bilinmiyorsa yok).
    public var subtitle: String? {
        switch kind {
        case .currentLocation: nil
        case .place(_, let subtitle, _): subtitle
        case .station(let station): station.network?.name
        }
    }

    /// Noktanın koordinatı; kullanıcının konumunda `nil` (konum ayrıca çözülür).
    public var coordinate: GeoCoordinate? {
        switch kind {
        case .currentLocation: nil
        case .place(_, _, let coordinate): coordinate
        case .station(let station): station.coordinate
        }
    }

    /// Noktanın koordinatı; kullanıcının konumuysa `currentLocation`.
    public func coordinate(currentLocation: GeoCoordinate?) -> GeoCoordinate? {
        isCurrentLocation ? currentLocation : coordinate
    }
}
