import CarPlay

/// Bataryanın araçta seçildiği kısa liste (`CPListTemplate`): durakta "Şarj bitti", yolda batarya sorusu ve
/// araçtan plan başlatırken eski ya da eksik batarya. İlk satır önerilen değerdir, altında notu durur.
enum CarPlayBatteryList {
    /// - Parameter onPick: Seçilen yüzde ve satırın bekleme göstergesini kapatan tamamlama.
    @MainActor
    static func make(
        _ choice: CarPlayBatteryChoice, onPick: @escaping (Int, @escaping () -> Void) -> Void
    ) -> CPListTemplate {
        let items = choice.options.indices.map { index in
            let percent = choice.options[index]
            let item = CPListItem(
                text: CarPlayPromptContent.batteryLabel(percent),
                detailText: index == 0 ? choice.suggestionNote : nil)
            item.handler = { _, completion in onPick(percent, completion) }
            return item
        }
        return CPListTemplate(
            title: CarPlayLaunchText.batteryTitle, sections: [CPListSection(items: items)])
    }
}
