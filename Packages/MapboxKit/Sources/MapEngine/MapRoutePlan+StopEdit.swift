import OnsarjDomain

extension MapRoutePlan {
    /// "Durağı düzenle" açıkken haritadaki işaretler: düzenlenen durak (içi boş halka ve şimşek) ve alternatifler
    /// (kart sırasıyla 1, 2, 3… numaralı, müsaitlik noktalı). Seçili kartın istasyonu büyür. Bu sırada planın diğer
    /// durakları ve balonları sönük, diğer plan alternatifleri gizlidir.
    public struct StopEdit: Equatable, Sendable {
        /// Bir istasyonun işareti.
        public struct Marker: Equatable, Sendable {
            public let stationID: Station.ID
            public let coordinate: GeoCoordinate
            public let availability: StationAvailability

            public init(stationID: Station.ID, coordinate: GeoCoordinate, availability: StationAvailability) {
                self.stationID = stationID
                self.coordinate = coordinate
                self.availability = availability
            }
        }

        /// Düzenlenen durak.
        public let current: Marker
        /// Süzgeçlere uyan alternatifler, kart sırasıyla; numarası sırası + 1.
        public let alternatives: [Marker]
        /// Seçili kartın istasyonu; kart istasyon göstermiyorsa (ör. "istasyon yok" kartı) `nil`.
        public let selectedStationID: Station.ID?

        public init(current: Marker, alternatives: [Marker], selectedStationID: Station.ID?) {
            self.current = current
            self.alternatives = alternatives
            self.selectedStationID = selectedStationID
        }
    }
}
