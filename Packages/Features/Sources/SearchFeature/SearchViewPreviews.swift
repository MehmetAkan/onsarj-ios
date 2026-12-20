import DesignSystem
import OnsarjDomain
import SwiftUI

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: başlangıç, yazma ve "arama kullanılamıyor" halleri, iPhone SE ve Pro Max × `Large` ve
/// `xxxLarge` × açık ve koyu. Ayrıca seçim kipi ("Durak ekle", "Benim konumum" satırıyla) aynı matriste.
/// Kaynaklar önizleme verisidir (`PreviewSearchSources`).
struct SearchViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]
    private enum Variant: String, CaseIterable {
        case initial = "Başlangıç"
        case typing = "Yazma"
        case unavailable = "Kullanılamıyor"

        var query: String { self == .initial ? "" : "Gazi" }
        var sources: SearchSources {
            self == .unavailable ? PreviewSearchSources.unavailableSources : PreviewSearchSources.sources
        }
    }

    static var previews: some View {
        Group {
            browsePreviews
            pickPreviews
        }
    }

    private static var browsePreviews: some View {
        ForEach(Variant.allCases, id: \.self) { variant in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        SearchPreviewHost(query: variant.query, sources: variant.sources)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName(
                                "\(variant.rawValue) · \(device) · \(typeSize) · "
                                    + (scheme == .dark ? "koyu" : "açık")
                            )
                    }
                }
            }
        }
    }

    private static var pickPreviews: some View {
        ForEach(devices, id: \.self) { device in
            ForEach(typeSizes, id: \.self) { typeSize in
                ForEach(schemes, id: \.self) { scheme in
                    SearchPreviewHost(query: "", mode: .pick(title: .addStop, offersCurrentLocation: true))
                        .environment(\.dynamicTypeSize, typeSize)
                        .preferredColorScheme(scheme)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName(
                            "Seçim · \(device) · \(typeSize) · " + (scheme == .dark ? "koyu" : "açık"))
                }
            }
        }
    }
}

/// Önizlemede sorguyu hazır yazılmış gösterir.
private struct SearchPreviewHost: View {
    let query: String
    var sources = PreviewSearchSources.sources
    var mode: SearchMode = .browse

    var body: some View {
        let model = SearchModel(mode: mode, sources: sources, onSubmit: { _ in }, onSelect: { _ in })
        model.query = query
        return SearchView(model: model)
    }
}
#endif
