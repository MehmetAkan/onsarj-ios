#if DEBUG
import DesignSystem
import SwiftUI

/// "Kaydedilenler" önizlemeleri: dolu ve boş; iPhone SE ve Pro Max × Large ve xxxLarge × açık ve koyu (CLAUDE.md 6.7).
struct SavedItemsPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]

    static var previews: some View {
        ForEach([false, true], id: \.self) { isEmpty in
            ForEach(devices, id: \.self) { device in
                ForEach([DynamicTypeSize.large, .xxxLarge], id: \.self) { size in
                    ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
                        host(isEmpty: isEmpty)
                            .dynamicTypeSize(size)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName("\(isEmpty ? "Boş" : "Dolu") · \(device) · \(size) · \(scheme)")
                    }
                }
            }
        }
    }

    private static func host(isEmpty: Bool) -> some View {
        Theme.backgroundPrimary
            .ignoresSafeArea()
            .sheet(isPresented: .constant(true)) {
                SavedItemsView(
                    sources: SavedItemsSources(
                        savedPlaces: PreviewSavedPlaceList(isEmpty: isEmpty),
                        savedPlans: PreviewSavedPlanList(isEmpty: isEmpty),
                        recentPlans: PreviewRecentPlanList(isEmpty: isEmpty)),
                    actions: SavedItemsActions(
                        onClose: {}, onOpenPlan: { _ in }, onOpenRecentPlan: { _ in }, onOpenPlace: { _ in },
                        onAddPlace: { _ in })
                )
            }
    }
}
#endif
