#if DEBUG
import DesignSystem
import SwiftUI

/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu tema, oyu olan istasyonda
/// kullanıcının oyuyla. Ayrıca oysuz, yükleniyor ve hata halleri en zor durumda, SE + `xxxLarge`, iki temada.
struct StationRatingsPagePreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]
    private static let states: [(String, PreviewStationRatings.Content)] = [
        ("oysuz", .empty), ("yükleniyor", .loading), ("hata", .failure),
    ]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        screen(.rated, myRating: 4)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName("\(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")")
                    }
                }
            }
            ForEach(states, id: \.0) { name, content in
                ForEach(schemes, id: \.self) { scheme in
                    screen(content, myRating: nil)
                        .environment(\.dynamicTypeSize, .xxxLarge)
                        .preferredColorScheme(scheme)
                        .previewDevice(PreviewDevice(rawValue: devices[0]))
                        .previewDisplayName("\(name) · SE · xxxLarge · \(scheme == .dark ? "koyu" : "açık")")
                }
            }
        }
    }

    @MainActor
    private static func screen(_ content: PreviewStationRatings.Content, myRating: Int?) -> some View {
        let sources = PreviewStationRatings.sources(
            stations: PreviewStationRepository(content: .rich), ratings: content)
        return StationRatingsPage(
            model: StationRatingsModel(
                stationID: PreviewStationDetails.station.id, myRating: myRating, sources: sources,
                changes: RatingChanges(summary: { _ in }, myRating: { _ in })),
            onBack: {}, onClose: {})
    }
}
#endif
