import OnsarjDomain

extension PlanResultModel {
    /// Plan alınamadığında ekranda gösterilen durum; her biri kendi mesajı ve eylemiyle (`PlanResultPage`).
    enum Failure: Error, Equatable {
        /// Mevcut şarj durumuyla hedefe ulaşılamıyor; plan seçenekleri önerilir.
        case unreachable
        /// Etkin araç yok; "Araç ekle" önerilir.
        case noVehicle
        /// Noktalar arasında karayolu yok; hedefleri düzenlemek önerilir. Mesaj nedeni ve sorunlu noktayı
        /// (`pointCount` noktalı taslakta) biliniyorsa söyler (`PlanNoRouteText`).
        case noRoute(NoRoadRoute, pointCount: Int)
        /// Bağlantı yok ya da zaman aşımı; tekrar denenir.
        case offline
        /// İstek sınırı aşıldı; biraz sonra tekrar denenir.
        case rateLimited
        /// Diğer hatalar; tekrar denenir.
        case other

        init(_ error: RoutePlanError, pointCount: Int) {
            switch error {
            case .unreachable: self = .unreachable
            case .noRoute(let problem): self = .noRoute(problem, pointCount: pointCount)
            case .offline: self = .offline
            case .rateLimited: self = .rateLimited
            case .unavailable, .failed, .expired, .batteryRequired: self = .other
            }
        }
    }
}
