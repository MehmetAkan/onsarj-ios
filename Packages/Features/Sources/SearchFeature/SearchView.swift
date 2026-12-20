import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfası (K-25): ana sayfadaki arama alanına dokununca uygulama katmanı bunu büyük bir
/// modal olarak sunar.
///
/// - **Başlangıç (alan boş):** kayıtlı yer çipleri ve geçmiş listesi. Geçmiş satırı sola kaydırılınca
///   silinir.
/// - **Yazma:** çipler ve geçmiş gizlenir; sorguya göre önce eşleşen istasyonlar, sonra yer önerileri gösterilir.
///   Seçilen yerin konumu alınırken satırda ilerleme göstergesi döner; alınamazsa kısa bir uyarı çıkar.
///
/// **Seçim kipi** (`SearchMode.pick`): bir rota noktası seçmek için açılır. Arama alanının üstünde başlık durur;
/// sunuluyorsa başlangıç halinin ilk satırı "Benim konumum"dur. Kayıtlı yerler ve geçmiş aynı kalır.
///
/// Sayfa açılınca arama alanı odaklanır ve klavye açılır; liste kaydırılınca klavye etkileşimli
/// kapanır. Ekran kendi geçişini yapmaz (CLAUDE.md 5.3 kural 1); kullanıcının isteklerini kapanışlarla
/// dışarı bildirir. Kaynakların somut uygulamasını bilmez; protokolleri `SearchSources` ile gelir.
public struct SearchView: View {
    @State private var model: SearchModel
    @FocusState private var isFieldFocused: Bool

    private let onClose: () -> Void
    private let onSetHome: () -> Void
    private let onSetWork: () -> Void
    private let onAddSaved: () -> Void

    /// - Parameters:
    ///   - sources: Yer araması, istasyonlar ve geçmiş.
    ///   - onClose: Kapat düğmesine dokunuldu.
    ///   - onSubmit: "Ara" düğmesi veya klavyenin arama tuşu; kırpılmış, boş olmayan sorguyla çağrılır.
    ///   - onSelect: Bir satır seçildi ve rota noktasına çözüldü.
    ///   - onSetHome: "Ev ekle" çipine dokunuldu.
    ///   - onSetWork: "İş ekle" çipine dokunuldu.
    ///   - onAddSaved: "Kayıtlı ekle" düğmesine dokunuldu.
    ///   - mode: Sayfanın kipi.
    ///   - onSelectCurrentLocation: Seçim kipinde "Benim konumum" satırına dokunuldu.
    ///   - onPlaceSaved: Kayıt kipinde seçilen yer kaydedildi.
    public init(
        sources: SearchSources,
        onClose: @escaping () -> Void,
        onSubmit: @escaping (String) -> Void,
        onSelect: @escaping (RoutePoint) -> Void,
        onSetHome: @escaping () -> Void,
        onSetWork: @escaping () -> Void,
        onAddSaved: @escaping () -> Void,
        mode: SearchMode = .browse,
        onSelectCurrentLocation: @escaping () -> Void = {},
        onPlaceSaved: @escaping (SavedPlace) -> Void = { _ in }
    ) {
        self.init(
            model: SearchModel(
                mode: mode,
                sources: sources,
                onSubmit: onSubmit,
                onSelect: onSelect,
                onSelectCurrentLocation: onSelectCurrentLocation,
                onPlaceSaved: onPlaceSaved
            ),
            onClose: onClose,
            onSetHome: onSetHome,
            onSetWork: onSetWork,
            onAddSaved: onAddSaved
        )
    }

    init(
        model: SearchModel,
        onClose: @escaping () -> Void = {},
        onSetHome: @escaping () -> Void = {},
        onSetWork: @escaping () -> Void = {},
        onAddSaved: @escaping () -> Void = {}
    ) {
        _model = State(initialValue: model)
        self.onClose = onClose
        self.onSetHome = onSetHome
        self.onSetWork = onSetWork
        self.onAddSaved = onAddSaved
    }

    public var body: some View {
        VStack(spacing: Spacing.md) {
            if let titleKey = Self.titleKey(model.mode) {
                pickTitle(titleKey)
            }
            SearchTopBar(
                query: $model.query,
                isFocused: $isFieldFocused,
                isTyping: model.hasQuery,
                onClear: model.clear,
                onClose: onClose,
                onSubmit: model.submit
            )
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.top, model.mode == .browse ? Spacing.xl : 0)

            List {
                switch model.phase {
                case .initial: initialSections
                case .typing where model.isSearchUnavailable: unavailableRow
                case .typing: suggestionRows
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .environment(\.defaultMinListRowHeight, Spacing.minTapTarget)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet)
        .task { await model.start() }
        .task { await model.trackLocation() }
        .task { isFieldFocused = true }
        .task(id: model.suggestionRequest) { await model.refreshSuggestions() }
        .statusToast(
            model.resolveFailure.map {
                StatusToast(.error, message: String(localized: "search.resolveFailed", bundle: .onsarj), id: $0)
            },
            placement: .top,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissResolveFailure
        )
        .statusToast(
            model.saveFailure.map { StatusToast(.error, message: Self.message(for: $0.error), id: $0.id) },
            placement: .top,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissSaveFailure
        )
    }

    // MARK: - Başlangıç

    @ViewBuilder private var initialSections: some View {
        if model.showsCurrentLocation {
            Button(action: model.selectCurrentLocation) {
                CurrentLocationRowView()
            }
            .buttonStyle(.plain)
            .listRowInsets(rowInsets)
            .listRowSeparatorTint(Theme.borderSubtle)
            .listRowBackground(Color.clear)
        }
        if !model.isSaving {
            sectionTitle("search.savedPlaces")
            SavedPlacesChips(onSetHome: onSetHome, onSetWork: onSetWork, onAddSaved: onAddSaved)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }

        if !model.history.isEmpty {
            sectionTitle("search.history")
                .padding(.top, Spacing.md)
            ForEach(model.history) { item in
                rowButton(item)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            Task { await model.deleteHistory(item.id) }
                        } label: {
                            Text("common.delete", bundle: .onsarj)
                        }
                    }
            }
        }
    }

    private func sectionTitle(_ key: LocalizedStringKey) -> some View {
        Text(key, bundle: .onsarj)
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
            .accessibilityAddTraits(.isHeader)
            .listRowInsets(rowInsets)
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    // MARK: - Seçim kipi

    private func pickTitle(_ key: LocalizedStringKey) -> some View {
        Text(key, bundle: .onsarj)
            .font(Typography.headline)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.top, Spacing.xl)
    }

    /// Seçim ve kayıt kiplerinin başlığı; göz atma kipinde başlık yok.
    private static func titleKey(_ mode: SearchMode) -> LocalizedStringKey? {
        switch mode {
        case .browse: nil
        case .pick(.addStop, _): "routePlanning.addStop"
        case .pick(.chooseStart, _): "routePlanning.chooseStart"
        case .pick(.chooseStop, _): "routePlanning.chooseStop"
        case .pick(.chooseDestination, _): "routePlanning.chooseDestination"
        case .save(.home): "search.save.home"
        case .save(.work): "search.save.work"
        case .save(.other): "search.save.other"
        }
    }

    private static func message(for error: SavedPlaceError) -> String {
        let key: String.LocalizationValue =
            switch error {
            case .listFull: "search.save.listFull"
            case .offline: "search.save.offline"
            default: "search.save.failed"
            }
        return String(localized: key, bundle: .onsarj)
    }

    // MARK: - Yazma

    private var suggestionRows: some View {
        ForEach(model.suggestions) { item in
            rowButton(item)
        }
    }

    /// 429 ve 503: arama şu an yapılamıyor.
    private var unavailableRow: some View {
        RetryMessage(
            Text("search.unavailable", bundle: .onsarj), retryTitle: Text("common.retry", bundle: .onsarj),
            onRetry: model.retrySuggestions
        )
        .padding(.top, Spacing.xl)
        .listRowInsets(rowInsets)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    // MARK: - Satır

    private func rowButton(_ item: SearchItem) -> some View {
        Button {
            Task { await model.select(item) }
        } label: {
            SearchRowView(row: item.row, isResolving: model.resolvingRowID == item.id)
        }
        .buttonStyle(.plain)
        .listRowInsets(rowInsets)
        .listRowSeparatorTint(Theme.borderSubtle)
        .listRowBackground(Color.clear)
    }

    private var rowInsets: EdgeInsets {
        EdgeInsets(top: 0, leading: Spacing.screenMargin, bottom: 0, trailing: Spacing.screenMargin)
    }
}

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
