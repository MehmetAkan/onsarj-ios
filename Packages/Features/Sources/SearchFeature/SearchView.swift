import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfası (K-25): ana sayfadaki arama alanına dokununca uygulama katmanı bunu büyük bir
/// modal olarak sunar.
///
/// - **Başlangıç (alan boş):** kayıtlı yer çipleri ve geçmiş listesi. Geçmiş satırı sola kaydırılınca
///   silinir. Kayıtlı ev, iş ve diğer yerlerin çipine dokunmak yeri doğrudan seçer; "Ev ekle", "İş ekle", "Kayıtlı
///   ekle" ve basılı tutunca çıkan "Konumu değiştir" bu sayfanın üstünde kaydetme aramasını açar (`SearchMode.save`);
///   kaydedilince çip dolar. "Sil" onay sorar. Kaydetme aramasının ilk satırı "Haritada seç"tir: tam ekran haritada
///   iğneyle seçilen nokta kaydedilir (`MapPinPickerView`).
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
    /// Çiplerden açılan kaydetme araması.
    private struct SaveRequest: Identifiable {
        let kind: SavedPlace.Kind
        var id: SavedPlace.Kind { kind }
    }

    @State private var model: SearchModel
    @FocusState private var isFieldFocused: Bool
    @State private var saveRequest: SaveRequest?
    /// Silinmesi onay bekleyen kayıtlı yer.
    @State private var pendingDelete: SavedPlace?
    /// Kayıt kipinde haritada iğneyle seçim açık.
    @State private var isPickingOnMap = false

    private let onClose: () -> Void

    /// - Parameters:
    ///   - sources: Yer araması, istasyonlar ve geçmiş.
    ///   - onClose: Kapat düğmesine dokunuldu.
    ///   - onSubmit: "Ara" düğmesi veya klavyenin arama tuşu; kırpılmış, boş olmayan sorguyla çağrılır.
    ///   - onSelect: Bir satır seçildi ve rota noktasına çözüldü.
    ///   - mode: Sayfanın kipi.
    ///   - onSelectCurrentLocation: Seçim kipinde "Benim konumum" satırına dokunuldu.
    ///   - onPlaceSaved: Kayıt kipinde seçilen yer kaydedildi.
    public init(
        sources: SearchSources,
        onClose: @escaping () -> Void,
        onSubmit: @escaping (String) -> Void,
        onSelect: @escaping (RoutePoint) -> Void,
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
            onClose: onClose
        )
    }

    init(model: SearchModel, onClose: @escaping () -> Void = {}) {
        _model = State(initialValue: model)
        self.onClose = onClose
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
        .statusToast(
            model.savedNotice.map {
                StatusToast(.success, message: String(localized: "saved.places.saved", bundle: .onsarj), id: $0)
            },
            placement: .top,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissSavedNotice
        )
        .sheet(item: $saveRequest) { request in
            saveSheet(request.kind)
        }
        .fullScreenCover(isPresented: $isPickingOnMap) {
            mapPicker
        }
        .confirmationDialog(
            Text("saved.places.deleteTitle", bundle: .onsarj), isPresented: isConfirmingDelete,
            titleVisibility: .visible, presenting: pendingDelete
        ) { place in
            Button(role: .destructive) {
                Task { await model.deleteSaved(place) }
            } label: {
                Text("common.delete", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
        } message: { place in
            Text(verbatim: SearchSavedPlaceText.name(of: place))
        }
    }

    // MARK: - Kayıtlı yerler

    /// Kaydetme araması: bu sayfanın üstünde, aynı kaynaklarla kayıt kipinde açılır. Kaydedilince kapanır ve çip
    /// dolar.
    private func saveSheet(_ kind: SavedPlace.Kind) -> some View {
        SearchView(
            model: SearchModel(
                mode: .save(kind), sources: model.sources, onSubmit: { _ in }, onSelect: { _ in },
                onPlaceSaved: { place in
                    saveRequest = nil
                    Task { await model.placeSaved(place) }
                }),
            onClose: { saveRequest = nil }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    /// Haritada seçim: seçilen nokta kaydedilir. Ekran hemen kapanır; kayıt başarısızsa bildirim bu sayfada çıkar,
    /// başarılıysa kaydetme sayfası da kapanır (`onPlaceSaved`).
    @ViewBuilder private var mapPicker: some View {
        if case .save(let kind) = model.mode {
            MapPinPickerView(
                model: MapPinPickerModel(
                    kind: kind, start: model.near, places: model.sources.places,
                    locationUpdates: model.sources.locationUpdates),
                onClose: { isPickingOnMap = false },
                onConfirm: { point in
                    isPickingOnMap = false
                    Task { await model.savePicked(point) }
                }
            )
            .onsarjDynamicTypeRange()
        }
    }

    private var isConfirmingDelete: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    // MARK: - Başlangıç

    @ViewBuilder private var initialSections: some View {
        if model.showsChooseOnMap {
            Button {
                isFieldFocused = false
                isPickingOnMap = true
            } label: {
                ChooseOnMapRowView()
            }
            .buttonStyle(.plain)
            .listRowInsets(rowInsets)
            .listRowSeparatorTint(Theme.borderSubtle)
            .listRowBackground(Color.clear)
        }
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
            SavedPlacesChips(
                places: model.savedPlaces, onUse: model.select,
                onSave: { saveRequest = SaveRequest(kind: $0) }, onDelete: { pendingDelete = $0 }
            )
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
