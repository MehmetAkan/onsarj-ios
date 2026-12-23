import Foundation
import Networking
import OnsarjDomain

@testable import RoutePlanningService

extension RemoteRoutePlanner {
    /// Bellekteki plan sunucusuna (`FixtureRoutePlanServer`) bağlı gerçek istemci. Sunucu planları kimlikleriyle
    /// saklar: bir planın alternatifleri aynı örnekten istenmelidir.
    static func fixture(
        vehicles: any VehicleRepository,
        estimator: any RouteEstimating,
        scenario: FixtureRoutePlanScenario = .default,
        timeZone: TimeZone
    ) -> RemoteRoutePlanner {
        let server = FixtureRoutePlanServer(
            vehicles: vehicles, estimator: estimator, scenario: scenario, timeZone: timeZone)
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: server.routes),
            tokens: StaticTokens())
        return RemoteRoutePlanner(client: client)
    }
}
