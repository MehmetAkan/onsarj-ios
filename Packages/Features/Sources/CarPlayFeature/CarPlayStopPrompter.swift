import CarPlay
import Localization

/// Sürücünün kararını bekleyen durumu (`CarPlayStopPrompt`) araçta Apple'ın harita üstü uyarısıyla gösterir; batarya
/// gereken kararda kısa bir liste açar. Pencereye bir şey çizilmez (Apple'ın navigasyon yetkisi koşulu).
///
/// - Aynı karar sürerken uyarı yeniden çıkmaz; değeri değişirse (telefonda düzeltilen batarya) metni güncellenir.
/// - Karar telefonda verilir ya da durum değişirse açık uyarı ve liste kapanır.
/// - Kaçırılan uyarı (süresi doldu, liste geri tuşuyla kapandı) gezinme çubuğundaki düğmeyle yeniden açılır.
@MainActor
final class CarPlayStopPrompter {
    private let mapTemplate: CPMapTemplate
    private let interfaceController: CPInterfaceController
    private let actions: CarPlayStopActions

    private(set) var prompt: CarPlayStopPrompt?
    private var alert: CPNavigationAlert?
    private var batteryList: CPListTemplate?
    /// Yeniden açma düğmesi değişti; gezinme çubuğu yenilenir.
    var onPromptChanged: () -> Void = {}

    init(mapTemplate: CPMapTemplate, interfaceController: CPInterfaceController, actions: CarPlayStopActions) {
        self.mapTemplate = mapTemplate
        self.interfaceController = interfaceController
        self.actions = actions
    }

    /// Kaçırılan uyarıyı yeniden açan düğmenin adı; karar beklenmiyorsa `nil`.
    var reopenTitle: String? {
        prompt.map { CarPlayPromptContent($0).reopenTitle }
    }

    func update(_ newPrompt: CarPlayStopPrompt?) {
        guard newPrompt != prompt else { return }
        let previous = prompt
        prompt = newPrompt
        if let newPrompt, previous?.identity == newPrompt.identity {
            refresh(with: newPrompt)
            return
        }
        close()
        if let newPrompt { present(newPrompt) }
        onPromptChanged()
    }

    /// Gezinme çubuğundaki düğme: uyarı ya da liste açık değilse uyarıyı yeniden gösterir.
    func reopen() {
        if let list = batteryList, !interfaceController.templates.contains(where: { $0 === list }) {
            batteryList = nil
        }
        guard let prompt, alert == nil, batteryList == nil else { return }
        present(prompt)
    }

    func alertDidDismiss(_ dismissed: CPNavigationAlert) {
        if dismissed === alert { alert = nil }
    }

    // MARK: - Uyarı

    private func present(_ prompt: CarPlayStopPrompt) {
        let content = CarPlayPromptContent(prompt)
        let alert = CPNavigationAlert(
            titleVariants: content.titles, subtitleVariants: content.subtitles, image: nil,
            primaryAction: action(content.primary, style: .default),
            secondaryAction: content.secondary.map { action($0, style: .cancel) },
            duration: content.duration)
        self.alert = alert
        guard mapTemplate.currentNavigationAlert != nil else {
            mapTemplate.present(navigationAlert: alert, animated: true)
            return
        }
        mapTemplate.dismissNavigationAlert(animated: false) { [weak self] _ in
            guard let self, self.alert === alert else { return }
            mapTemplate.present(navigationAlert: alert, animated: true)
        }
    }

    private func refresh(with prompt: CarPlayStopPrompt) {
        guard let alert else { return }
        let content = CarPlayPromptContent(prompt)
        alert.updateTitleVariants(content.titles, subtitleVariants: content.subtitles)
    }

    private func close() {
        if alert != nil {
            alert = nil
            mapTemplate.dismissNavigationAlert(animated: true) { _ in }
        }
        if batteryList != nil {
            batteryList = nil
            interfaceController.popToRootTemplate(animated: true, completion: nil)
        }
    }

    private func action(_ button: CarPlayPromptContent.Button, style: CPAlertAction.Style) -> CPAlertAction {
        CPAlertAction(title: button.title, style: style) { [weak self] _ in
            self?.perform(button.action)
        }
    }

    private func perform(_ action: CarPlayPromptContent.Action) {
        alert = nil
        if let choice = actions.perform(action, for: prompt) { showBatteryList(choice) }
    }

    // MARK: - Batarya listesi

    /// Bataryanın seçildiği liste; ilk satır önerilen değer ("Planlanan" / "Tahmini"). Seçilince liste kapanır.
    private func showBatteryList(_ choice: CarPlayBatteryChoice) {
        let items = choice.options.indices.map { batteryItem(choice, at: $0) }
        let list = CPListTemplate(
            title: CarPlayPromptContent.text("carplay.battery.title"), sections: [CPListSection(items: items)])
        batteryList = list
        interfaceController.pushTemplate(list, animated: true, completion: nil)
    }

    private func batteryItem(_ choice: CarPlayBatteryChoice, at index: Int) -> CPListItem {
        let percent = choice.options[index]
        let item = CPListItem(
            text: CarPlayPromptContent.batteryLabel(percent), detailText: index == 0 ? choice.suggestionNote : nil)
        item.handler = { [weak self] _, completion in
            self?.batteryList = nil
            self?.interfaceController.popToRootTemplate(animated: true, completion: nil)
            choice.pick(percent)
            completion()
        }
        return item
    }
}
