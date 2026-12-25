import CarPlay
import MapKit
import NavigationEngine
import OnsarjDomain
import UIKit

/// Telefonda başlayan navigasyonu araç ekranına yansıtır: araçtaki yolculuğu (`CPNavigationSession`) açar, manevra
/// kartını ve tahminleri günceller, varışta ya da navigasyon bitince yolculuğu kapatır. Navigasyonun kendisi tek
/// oturumdadır (CLAUDE.md 5.3 kural 5); bu sınıf yalnızca onun durumunu (`CarPlayGuidanceState`) araca çevirir.
///
/// Apple kuralları (CarPlay Developer Guide, navigasyon): rota hesaplanırken yolculuk "yükleniyor" olarak bekler;
/// manevra kartı yeni manevrada yenilenir, aradaki mesafe değişimleri yalnızca görünen değer değişince gönderilir;
/// araç kendi navigasyonunu başlatırsa (`carDidCancel`) yolculuk hemen bırakılır.
@MainActor
final class CarPlayGuidance {
    private let mapTemplate: CPMapTemplate
    private let symbolImage: (NavigationManeuver.Kind) -> UIImage?

    private var trip: CPTrip?
    private var planID: RoutePlan.ID?
    private var session: CPNavigationSession?
    private var shown: (maneuver: NavigationManeuver, carManeuver: CPManeuver)?
    private var maneuverEstimate: CarPlayTravelEstimate?
    private var tripEstimate: CarPlayTravelEstimate?

    /// - Parameter symbolImage: Manevra simgesi; açık ve koyu sürümüyle (`CPManeuver.symbolImage`).
    init(mapTemplate: CPMapTemplate, symbolImage: @escaping (NavigationManeuver.Kind) -> UIImage?) {
        self.mapTemplate = mapTemplate
        self.symbolImage = symbolImage
    }

    /// Yolculuk araçta açık mı; "Bitir" düğmesi buna göre gösterilir.
    var isActive: Bool { session != nil }

    func update(_ state: CarPlayGuidanceState, request: NavigationRequest?) {
        switch state {
        case .idle:
            session?.cancelTrip()
            reset()
        case .loading:
            openSession(for: request)?.pauseTrip(for: .loading, description: nil)
        case .atStop(let index):
            let name = request.flatMap { $0.stops.indices.contains(index) ? $0.stops[index].name : nil }
            openSession(for: request)?.pauseTrip(for: .arrived, description: name)
        case .arrived:
            session?.finishTrip()
            reset()
        case .guiding(let guidance):
            guard let session = openSession(for: request) else { return }
            show(guidance, in: session)
        }
    }

    /// Araç kendi navigasyonunu başlattı ya da sürücü yolculuğu araçta kapattı; sistem yolculuğu zaten bitirdi.
    func carDidCancel() {
        reset()
    }

    /// Sıradaki manevra öncekinden farklıysa (`isNewManeuver`) kart yenilenir.
    nonisolated static func isNewManeuver(
        _ maneuver: NavigationManeuver, comparedTo shown: NavigationManeuver?
    ) -> Bool {
        guard let shown else { return true }
        return maneuver.kind != shown.kind || maneuver.text != shown.text
    }

    // MARK: - Yolculuk

    /// Yolculuk açık değilse ya da plan değiştiyse (yolda yeni plan) araçta yolculuk açar.
    private func openSession(for request: NavigationRequest?) -> CPNavigationSession? {
        guard let request else { return session }
        if let session, planID == request.planID { return session }
        session?.cancelTrip()
        reset()
        let trip = Self.trip(for: request)
        let session = mapTemplate.startNavigationSession(for: trip)
        self.trip = trip
        self.session = session
        planID = request.planID
        return session
    }

    private func show(_ guidance: CarPlayGuidanceState.Guidance, in session: CPNavigationSession) {
        if let maneuver = guidance.maneuver {
            if Self.isNewManeuver(maneuver, comparedTo: shown?.maneuver) {
                let carManeuver = carManeuver(for: maneuver, estimate: guidance.maneuverEstimate)
                session.upcomingManeuvers = [carManeuver]
                shown = (maneuver, carManeuver)
                maneuverEstimate = guidance.maneuverEstimate
            } else if let shown, let estimate = guidance.maneuverEstimate, estimate != maneuverEstimate {
                session.updateEstimates(estimate.travelEstimates, for: shown.carManeuver)
                maneuverEstimate = estimate
            }
        }
        if let trip, let estimate = guidance.tripEstimate, estimate != tripEstimate {
            mapTemplate.updateEstimates(estimate.travelEstimates, for: trip)
            tripEstimate = estimate
        }
    }

    private func carManeuver(for maneuver: NavigationManeuver, estimate: CarPlayTravelEstimate?) -> CPManeuver {
        let carManeuver = CPManeuver()
        carManeuver.instructionVariants = [maneuver.text]
        carManeuver.symbolImage = symbolImage(maneuver.kind)
        carManeuver.initialTravelEstimates = estimate?.travelEstimates
        if #available(iOS 17.4, *) {
            carManeuver.maneuverType = maneuver.kind.carPlayType
        }
        return carManeuver
    }

    private func reset() {
        session = nil
        trip = nil
        planID = nil
        shown = nil
        maneuverEstimate = nil
        tripEstimate = nil
    }

    // MARK: - Yolculuk tanımı

    private static func trip(for request: NavigationRequest) -> CPTrip {
        let destination = request.stops.last
        let destinationItem = mapItem(at: destination?.coordinate ?? request.origin)
        destinationItem.name = destination?.name
        let choice = CPRouteChoice(
            summaryVariants: [destination?.name].compactMap { $0 }, additionalInformationVariants: [],
            selectionSummaryVariants: [])
        return CPTrip(origin: mapItem(at: request.origin), destination: destinationItem, routeChoices: [choice])
    }

    private static func mapItem(at coordinate: GeoCoordinate) -> MKMapItem {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        if #available(iOS 26, *) {
            return MKMapItem(location: location, address: nil)
        }
        return MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
    }
}
