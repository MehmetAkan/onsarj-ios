import OnsarjDomain

/// Kayıtlı planlar listesinin modeli.
typealias SavedPlansModel = SavedListModel<SavedPlan>

/// Kayıtlı yerler listesinin modeli.
typealias SavedPlacesModel = SavedListModel<SavedPlace>

/// Son planlar listesinin modeli.
typealias RecentPlansModel = SavedListModel<RecentPlan>

extension SavedListSource where Item == SavedPlan {
    init(_ plans: any SavedPlans) {
        self.init(
            items: { try await plans.savedPlans() },
            rename: { try await plans.rename($0, to: $1) },
            delete: { try await plans.delete($0) },
            failure: { error in
                switch error as? SavedPlanError {
                case .notFound: .notFound
                case .invalidName: .invalidName
                default: .other
                }
            },
            textPrefix: "saved.plans",
            maximumNameLength: SavedPlan.maximumNameLength)
    }
}

extension SavedListSource where Item == SavedPlace {
    init(_ places: any SavedPlaces) {
        self.init(
            items: { try await places.savedPlaces() },
            rename: { try await places.rename($0, to: $1) },
            delete: { try await places.delete($0) },
            failure: { error in
                switch error as? SavedPlaceError {
                case .notFound: .notFound
                case .invalidName: .invalidName
                default: .other
                }
            },
            textPrefix: "saved.places",
            maximumNameLength: SavedPlace.maximumNameLength)
    }
}

extension SavedListSource where Item == RecentPlan {
    init(_ plans: any RecentPlans) {
        self.init(
            items: { try await plans.recentPlans() },
            rename: nil,
            delete: { try await plans.delete($0) },
            failure: { error in
                error as? SavedPlanError == .notFound ? .notFound : .other
            },
            textPrefix: "saved.recent",
            maximumNameLength: 0)
    }
}
