/// Noktalar arasındaki ön rotanın kaynağı (Hedefler ekranındaki "Tahmini rota").
public protocol RouteEstimating: Sendable {
    /// Sıralı noktalar arasındaki ön rota. Hata `RouteEstimateError`.
    func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimate
}
