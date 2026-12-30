import CarPlay
import DesignSystem
import MapKit
import Observation
import OnsarjCore
import OnsarjDomain

/// Araçtan başlatma akışını (`CarPlayLaunchModel`) Apple'ın şablonlarıyla gösterir: açılış listesi
/// (`CPListTemplate`), batarya listesi, planların özeti ve "Başlat" (harita şablonunda yolculuk önizlemesi) ve hata
/// uyarısı (`CPAlertTemplate`). Seçilen satır plan gelene kadar Apple'ın bekleme göstergesini taşır.
@MainActor
final class CarPlayLauncher {
    let model: CarPlayLaunchModel
    private let mapTemplate: CPMapTemplate
    private let interfaceController: CPInterfaceController
    private var list: CPListTemplate?
    private var batteryList: CPListTemplate?
    private var placesList: CPListTemplate?
    private var alert: CPAlertTemplate?
    /// Seçilen satırın bekleme göstergesi; plan gelince ya da hata olunca kapanır.
    private var pendingCompletion: (() -> Void)?
    /// Önizlenen planlar; önizleme kapalıyken boş.
    private(set) var previewedPlans: [RoutePlan] = []
    /// Önizlenen plan kullanıcının konumundan mı başlıyor.
    private(set) var previewStartsAtCurrentLocation = false
    /// Önizleme açıldı ya da kapandı; gezinme çubuğu ve harita yenilenir.
    var onPreviewChanged: () -> Void = {}

    init(model: CarPlayLaunchModel, mapTemplate: CPMapTemplate, interfaceController: CPInterfaceController) {
        self.model = model
        self.mapTemplate = mapTemplate
        self.interfaceController = interfaceController
        observe()
    }

    /// Planların özeti haritada gösteriliyor ("Başlat" bekleniyor).
    var isPreviewing: Bool {
        !previewedPlans.isEmpty
    }

    /// "Başlat": önizlemede seçilen plan.
    func start(_ choice: CPRouteChoice) {
        guard let planID = Self.planID(of: choice) else { return }
        Task { await model.start(planID) }
    }

    /// Rota seçeneğinin planı (`CPRouteChoice.userInfo`).
    static func planID(of choice: CPRouteChoice) -> RoutePlan.ID? {
        (choice.userInfo as? String).map(RoutePlan.ID.init)
    }

    /// Şablon kapandı; sürücü geri tuşuyla çıktıysa akış bir adım geri gider.
    func templateDidDisappear(_ template: CPTemplate) {
        let stack = interfaceController.templates
        if let batteryList, template === batteryList, !stack.contains(where: { $0 === batteryList }) {
            self.batteryList = nil
            if case .battery = model.phase { model.showList() }
        }
        if let placesList, template === placesList, !stack.contains(where: { $0 === placesList }) {
            self.placesList = nil
            if case .places = model.phase { model.showList() }
        }
        if let list, template === list, !stack.contains(where: { $0 === list }) {
            self.list = nil
            if case .list = model.phase { model.close() }
            if case .blocked = model.phase { model.close() }
            if case .loading = model.phase { model.close() }
        }
    }

    private func observe() {
        withObservationTracking {
            render(model.phase)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func render(_ phase: CarPlayLaunchModel.Phase) {
        if case .planning = phase {} else { finishPending() }
        if case .failed = phase {} else { dismissAlert() }
        show(phase)
    }

    private func show(_ phase: CarPlayLaunchModel.Phase) {
        switch phase {
        case .closed: closeAll()
        case .loading, .blocked, .list: showList(phase)
        case .places(let places): showPlaces(places)
        case .battery(_, let suggested): showBattery(suggested: suggested)
        case .planning: break
        case .preview(let entry, let plans): showPreview(entry, plans: plans)
        case .starting: hidePreview()
        case .failed(_, let failure): showFailure(failure)
        }
    }

    // MARK: - Liste

    private func showList(_ phase: CarPlayLaunchModel.Phase) {
        hidePreview()
        popAbove(list)
        let template = list ?? CPListTemplate(title: CarPlayLaunchText.title, sections: [])
        template.updateSections(sections(for: phase))
        let empty = emptyText(for: phase)
        template.emptyViewTitleVariants = empty.map { [$0.title] } ?? []
        template.emptyViewSubtitleVariants = empty.map { [$0.message] } ?? []
        guard list == nil else {
            if !interfaceController.templates.contains(where: { $0 === template }) {
                Log(.navigation).error("Araç: açılış listesi açık sayılıyor ama ekranda değil; yeniden sunulmadı.")
            }
            return
        }
        list = template
        interfaceController.pushTemplate(template, animated: true, completion: nil)
        Log(.navigation).notice("Araç: açılış listesi sunuldu.")
    }

    private func sections(for phase: CarPlayLaunchModel.Phase) -> [CPListSection] {
        guard case .list(let entries) = phase else { return [] }
        var sections: [CPListSection] = []
        if let resume = entries.resume {
            let item = CPListItem(
                text: CarPlayLaunchText.resumeTitle(resume), detailText: CarPlayLaunchText.resumeDetail)
            item.handler = { [weak self] _, completion in
                Task {
                    await self?.model.resume()
                    completion()
                }
            }
            sections.append(
                CPListSection(items: [item], header: CarPlayLaunchText.resumeSection, sectionIndexTitle: nil))
        }
        if !entries.shortcuts.isEmpty { sections.append(section(entries.shortcuts, header: nil)) }
        if !entries.recent.isEmpty {
            sections.append(section(entries.recent, header: CarPlayLaunchText.recentSection, icon: .history))
        }
        if !entries.saved.isEmpty {
            sections.append(section(entries.saved, header: CarPlayLaunchText.savedSection))
        }
        if !entries.places.isEmpty { sections.append(placesRow) }
        return sections
    }

    /// Diğer kayıtlı yerleri açan tek satır.
    private var placesRow: CPListSection {
        let item = CPListItem(text: CarPlayLaunchText.placesTitle, detailText: nil, image: image(.place))
        item.accessoryType = .disclosureIndicator
        item.handler = { [weak self] _, completion in
            self?.model.showPlaces()
            completion()
        }
        return CPListSection(items: [item])
    }

    private func showPlaces(_ places: [CarPlayPlanEntry]) {
        hidePreview()
        popAbove(placesList)
        guard placesList == nil else { return }
        let template = CPListTemplate(
            title: CarPlayLaunchText.placesTitle, sections: [section(places, header: nil, icon: .place)])
        placesList = template
        interfaceController.pushTemplate(template, animated: true, completion: nil)
    }

    /// Verilen şablonun üstündeki listeler (batarya, yerler) kapanır; şablon yoksa yalnızca kayıtlar silinir.
    private func popAbove(_ template: CPListTemplate?) {
        if template !== placesList { placesList = nil }
        batteryList = nil
        guard let template, interfaceController.topTemplate !== template,
            interfaceController.templates.contains(where: { $0 === template })
        else { return }
        interfaceController.pop(to: template, animated: true, completion: nil)
    }

    /// - Parameter icon: Satırların simgesi; Ev ve İş kendi simgesini taşır, `nil` ise simge yok (Kayıtlı planlar).
    private func section(_ entries: [CarPlayPlanEntry], header: String?, icon: AppIcon? = nil) -> CPListSection {
        let items = entries.map { entry in
            let rowIcon = Self.icon(for: entry.shortcut) ?? icon
            let item = CPListItem(text: entry.title, detailText: entry.detail, image: rowIcon.map(image))
            item.handler = { [weak self] _, completion in
                self?.finishPending()
                self?.pendingCompletion = completion
                Task { await self?.model.select(entry) }
            }
            return item
        }
        return CPListSection(items: items, header: header, sectionIndexTitle: nil)
    }

    private static func icon(for shortcut: CarPlayShortcutPlace?) -> AppIcon? {
        switch shortcut {
        case .home: .home
        case .work: .work
        case nil: nil
        }
    }

    /// Satır simgesi, aracın ekran ölçeğinde açık ve koyu sürümüyle.
    private func image(_ icon: AppIcon) -> UIImage {
        CarPlayButtonImage.make(icon, scale: interfaceController.carTraitCollection.displayScale)
    }

    private func emptyText(for phase: CarPlayLaunchModel.Phase) -> (title: String, message: String)? {
        switch phase {
        case .loading: (CarPlayLaunchText.loading, "")
        case .blocked(let blocker): CarPlayLaunchText.blocked(blocker)
        case .list(let entries) where entries.isEmpty: CarPlayLaunchText.empty(entries)
        default: nil
        }
    }

    // MARK: - Batarya

    private func showBattery(suggested: Int?) {
        guard batteryList == nil else { return }
        let choice = CarPlayBatteryChoice(
            options: CarPlayLaunchText.batteryOptions(suggested: suggested),
            suggestionNote: CarPlayLaunchText.batteryNote(suggested: suggested), pick: { _ in })
        let template = CarPlayBatteryList.make(choice) { [weak self] percent, completion in
            self?.finishPending()
            self?.pendingCompletion = completion
            Task { await self?.model.chooseBattery(percent) }
        }
        batteryList = template
        interfaceController.pushTemplate(template, animated: true, completion: nil)
    }

    // MARK: - Önizleme

    private func showPreview(_ entry: CarPlayPlanEntry, plans: [RoutePlan]) {
        list = nil
        batteryList = nil
        placesList = nil
        interfaceController.popToRootTemplate(animated: true, completion: nil)
        previewedPlans = plans
        previewStartsAtCurrentLocation = entry.draft.origin.isCurrentLocation
        mapTemplate.showTripPreviews([Self.trip(entry, plans: plans)], textConfiguration: Self.previewText)
        onPreviewChanged()
    }

    private func hidePreview() {
        guard isPreviewing else { return }
        previewedPlans = []
        mapTemplate.hideTripPreviews()
        onPreviewChanged()
    }

    private static var previewText: CPTripPreviewTextConfiguration {
        CPTripPreviewTextConfiguration(
            startButtonTitle: CarPlayLaunchText.start, additionalRoutesButtonTitle: nil, overviewButtonTitle: nil)
    }

    /// Yolculuk: başlangıç ve hedef, her plan bir rota seçeneği (özet ve süre/mesafe).
    private static func trip(_ entry: CarPlayPlanEntry, plans: [RoutePlan]) -> CPTrip {
        let choices = plans.map { plan in
            let choice = CPRouteChoice(
                summaryVariants: CarPlayLaunchText.summary(plan),
                additionalInformationVariants: [CarPlayLaunchText.details(plan)],
                selectionSummaryVariants: CarPlayLaunchText.summary(plan))
            choice.userInfo = plan.id.rawValue
            return choice
        }
        let destination = MKMapItem(placemark: MKPlacemark(coordinate: Self.coordinate(plans.first?.destination)))
        destination.name = plans.first.map { CarPlayLaunchText.destinationName($0, entry: entry) } ?? entry.title
        let origin = MKMapItem(placemark: MKPlacemark(coordinate: Self.coordinate(plans.first?.stops.first)))
        origin.name = CarPlayLaunchText.originName(entry)
        return CPTrip(origin: origin, destination: destination, routeChoices: choices)
    }

    private static func coordinate(_ stop: RoutePlanStop?) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: stop?.coordinate.latitude ?? 0, longitude: stop?.coordinate.longitude ?? 0)
    }

    // MARK: - Hata ve kapanış

    private func showFailure(_ failure: CarPlayLaunchFailure) {
        hidePreview()
        guard alert == nil else { return }
        var actions = [
            CPAlertAction(title: CarPlayLaunchText.close, style: .cancel) { [weak self] _ in
                self?.model.showList()
            }
        ]
        if failure.isRetryable {
            actions.insert(
                CPAlertAction(title: CarPlayLaunchText.retry, style: .default) { [weak self] _ in
                    Task { await self?.model.retry() }
                }, at: 0)
        }
        let template = CPAlertTemplate(titleVariants: [CarPlayLaunchText.failure(failure)], actions: actions)
        alert = template
        interfaceController.presentTemplate(template, animated: true, completion: nil)
    }

    private func dismissAlert() {
        guard alert != nil else { return }
        alert = nil
        interfaceController.dismissTemplate(animated: true, completion: nil)
    }

    private func closeAll() {
        hidePreview()
        guard list != nil || batteryList != nil || placesList != nil else { return }
        list = nil
        batteryList = nil
        placesList = nil
        interfaceController.popToRootTemplate(animated: true, completion: nil)
    }

    private func finishPending() {
        pendingCompletion?()
        pendingCompletion = nil
    }
}
