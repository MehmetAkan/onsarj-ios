import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Kaydedilenler": ana sayfadaki yer imi düğmesiyle ve navigasyonun alt menüsünden açılan modal. Üstte başlık ve X;
/// altında tek kaydırılan sayfada önce kayıtlı yerler (yan yana kartlar), sonra iki sekme: kayıtlı planlar ve son
/// planlar (backend'deki liste; kaldırma onay sormaz, plan silinmez). Açılışta kayıtlı planlar seçilidir; iki liste
/// birlikte yüklenir, sekme değiştirmek beklemez.
///
/// Kartların üç noktası gruplanmış seçenekler menüsünü (`ActionMenu`) açar; silme onay sorusundan sonra yapılır.
/// Yalnızca hesaplı kullanıcıya açılır (K-30). Plan ya da yer açmak, yer eklemek dışarı bildirilir; geçişler uygulama
/// katmanının işidir (CLAUDE.md 5.3 kural 1).
public struct SavedItemsView: View {
    /// Silinmek üzere onay bekleyen kayıt.
    enum Deletion {
        case plan(SavedPlan)
        case place(SavedPlace)
    }

    /// Planlar bölümünün sekmesi.
    enum PlanTab: Hashable {
        case saved
        case recent
    }

    @State private var places: SavedPlacesModel
    @State private var plans: SavedPlansModel
    @State private var recent: RecentPlansModel
    @State private var planTab: PlanTab = .saved
    @State private var menu: ActionMenu?
    @State private var renaming: SavedRenameSheet.Target?
    @State private var pendingDelete: Deletion?
    private let actions: SavedItemsActions
    private let placesRevision: Int

    /// - Parameters:
    ///   - placesRevision: Ekranın dışında bir yer kaydedilince artar; yerler yeniden yüklenir ve yeşil bildirim çıkar.
    public init(
        sources: SavedItemsSources,
        actions: SavedItemsActions,
        placesRevision: Int = 0
    ) {
        _places = State(initialValue: SavedPlacesModel(source: SavedListSource(sources.savedPlaces)))
        _plans = State(initialValue: SavedPlansModel(source: SavedListSource(sources.savedPlans)))
        _recent = State(initialValue: RecentPlansModel(source: SavedListSource(sources.recentPlans)))
        self.actions = actions
        self.placesRevision = placesRevision
    }

    public var body: some View {
        VStack(spacing: Spacing.lg) {
            ModalHeader(
                Text("saved.title", bundle: .onsarj), closeLabel: Text("common.close", bundle: .onsarj),
                onClose: actions.onClose)
            content
        }
        .background(Theme.backgroundSheet)
        .task(id: placesRevision) { await places.load() }
        .onChange(of: placesRevision) { places.toast = .success(SavedText.localized("saved.places.saved")) }
        .task {
            async let plansLoaded: Void = plans.load()
            await recent.load()
            await plansLoaded
        }
        .sheet(item: $renaming) { target in
            SavedRenameSheet(target: target, onDone: { renaming = nil })
                .onsarjDynamicTypeRange()
        }
        .confirmationDialog(
            deletionTitle, isPresented: isConfirmingDelete, titleVisibility: .visible, presenting: pendingDelete
        ) { deletion in
            Button(role: .destructive) {
                Task { await delete(deletion) }
            } label: {
                Text("common.delete", bundle: .onsarj)
            }
            Button(SavedText.localized("common.cancel"), role: .cancel) {}
        } message: { deletion in
            Text(Self.name(of: deletion))
        }
        .actionMenu($menu)
        .statusToast(
            places.toast ?? plans.toast ?? recent.toast,
            placement: .modalHeader(leadingButton: false),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: {
                places.toast = nil
                plans.toast = nil
                recent.toast = nil
            }
        )
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SavedPlacesSection(
                    model: places, onOpen: open, onAdd: actions.onAddPlace,
                    onMore: { menu = placeMenu($0) })
                planLists
            }
            .padding(.bottom, Spacing.xl)
        }
        .refreshable {
            async let placesLoaded: Void = places.load()
            async let plansLoaded: Void = plans.load()
            await recent.load()
            await plansLoaded
            await placesLoaded
        }
    }

    private var planLists: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            SegmentedControl(
                selection: $planTab,
                segments: [
                    .init(.saved, title: "saved.plans.title", icon: .savedPlansTab),
                    .init(.recent, title: "saved.recent.title", icon: .history),
                ],
                bundle: .onsarj, style: .capsule
            )
            .padding(.horizontal, Spacing.screenMargin)
            .accessibilityIdentifier("savedItems.planTabs")
            switch planTab {
            case .saved:
                SavedPlansSection(model: plans, onOpen: actions.onOpenPlan, onMore: { menu = planMenu($0) })
            case .recent:
                RecentPlansSection(
                    model: recent, onOpen: actions.onOpenRecentPlan, onMore: { menu = recentMenu($0) })
            }
        }
    }

    // MARK: - Menüler

    private func planMenu(_ plan: SavedPlan) -> ActionMenu {
        SavedItemMenus.plan(
            plan, open: { actions.onOpenPlan(plan) },
            rename: {
                renaming = SavedRenameSheet.Target(
                    id: plan.id.rawValue, name: plan.name, maximumLength: SavedPlan.maximumNameLength,
                    textPrefix: "saved.plans", validName: SavedPlan.validName,
                    save: { await plans.rename(plan, to: $0) })
            },
            delete: { pendingDelete = .plan(plan) })
    }

    private func recentMenu(_ plan: RecentPlan) -> ActionMenu {
        SavedItemMenus.recent(
            plan, open: { actions.onOpenRecentPlan(plan) },
            remove: { Task { await recent.delete(plan) } })
    }

    private func placeMenu(_ place: SavedPlace) -> ActionMenu {
        SavedItemMenus.place(
            place, route: { open(place) },
            rename: {
                renaming = SavedRenameSheet.Target(
                    id: place.id.rawValue, name: place.name, maximumLength: SavedPlace.maximumNameLength,
                    textPrefix: "saved.places", validName: SavedPlace.validName,
                    save: { await places.rename(place, to: $0) })
            },
            changeLocation: { actions.onAddPlace(place.kind) },
            delete: { pendingDelete = .place(place) })
    }

    private func open(_ place: SavedPlace) {
        actions.onOpenPlace(place.routePoint(named: SavedText.name(of: place)))
    }

    // MARK: - Silme

    private var deletionTitle: Text {
        switch pendingDelete {
        case .place: Text("saved.places.deleteTitle", bundle: .onsarj)
        case .plan, nil: Text("saved.plans.deleteTitle", bundle: .onsarj)
        }
    }

    private static func name(of deletion: Deletion) -> String {
        switch deletion {
        case .plan(let plan): plan.name
        case .place(let place): SavedText.name(of: place)
        }
    }

    private func delete(_ deletion: Deletion) async {
        switch deletion {
        case .plan(let plan): await plans.delete(plan)
        case .place(let place): await places.delete(place)
        }
    }

    private var isConfirmingDelete: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }
}
