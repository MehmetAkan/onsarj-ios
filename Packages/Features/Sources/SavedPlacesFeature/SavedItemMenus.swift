import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Kartların üç nokta menüleri (`ActionMenu`). Silme her zaman son ve kendi grubundadır.
enum SavedItemMenus {
    static func plan(
        _ plan: SavedPlan, open: @escaping () -> Void, rename: @escaping () -> Void, delete: @escaping () -> Void
    ) -> ActionMenu {
        ActionMenu(
            title: Text(plan.name), icon: .saved,
            groups: [
                [
                    item("savedPlans.menu.open", "saved.menu.openPlan", .open, open),
                    item("savedPlans.menu.rename", "saved.plans.rename", .edit, rename),
                ],
                [deleteItem("savedPlans.menu.delete", delete)],
            ])
    }

    /// Son plan: aç ve listeden kaldır (adlandırılamaz).
    static func recent(
        _ plan: RecentPlan, open: @escaping () -> Void, remove: @escaping () -> Void
    ) -> ActionMenu {
        ActionMenu(
            title: Text(SavedText.destinationName(of: plan)), icon: .history,
            groups: [
                [item("recentPlans.menu.open", "saved.menu.openPlan", .open, open)],
                [
                    ActionMenuItem(
                        id: "recentPlans.menu.remove", title: Text("saved.recent.remove", bundle: .onsarj),
                        icon: .delete, role: .destructive, action: remove)
                ],
            ])
    }

    /// Ev ve işin adı türünden gelir; onlarda "Adı düzenle" yerine "Konumu değiştir" sunulur.
    static func place(
        _ place: SavedPlace,
        route: @escaping () -> Void,
        rename: @escaping () -> Void,
        changeLocation: @escaping () -> Void,
        delete: @escaping () -> Void
    ) -> ActionMenu {
        let edit =
            place.kind == .other
            ? item("savedPlaces.menu.rename", "saved.plans.rename", .edit, rename)
            : item("savedPlaces.menu.changeLocation", "saved.menu.changeLocation", .changeLocation, changeLocation)
        return ActionMenu(
            title: Text(SavedText.name(of: place)), icon: SavedText.icon(of: place.kind),
            groups: [
                [item("savedPlaces.menu.route", "saved.menu.route", .directions, route), edit],
                [deleteItem("savedPlaces.menu.delete", delete)],
            ])
    }

    private static func item(
        _ id: String, _ key: String, _ icon: AppIcon, _ action: @escaping () -> Void
    ) -> ActionMenuItem {
        ActionMenuItem(id: id, title: Text(LocalizedStringKey(key), bundle: .onsarj), icon: icon, action: action)
    }

    private static func deleteItem(_ id: String, _ action: @escaping () -> Void) -> ActionMenuItem {
        ActionMenuItem(
            id: id, title: Text("common.delete", bundle: .onsarj), icon: .delete, role: .destructive, action: action)
    }
}
