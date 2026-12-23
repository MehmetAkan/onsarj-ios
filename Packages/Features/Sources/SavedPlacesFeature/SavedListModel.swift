import DesignSystem
import Foundation
import Observation
import OnsarjDomain

/// Kayıtlı bir listenin (yerler ya da planlar) kaynağı: listeleme, yeniden adlandırma, silme ve hataların türü.
struct SavedListSource<Item: Identifiable & Equatable & Sendable>: Sendable where Item.ID: Sendable {
    /// Kaynağın hata türü; ekran yalnızca bu üç durumu ayırır.
    enum Failure {
        case notFound
        case invalidName
        case other
    }

    let items: @Sendable () async throws -> [Item]
    /// `nil`: liste adlandırılamaz (son planlar); ekran adlandırma sunmaz.
    let rename: (@Sendable (Item.ID, String) async throws -> Item)?
    let delete: @Sendable (Item.ID) async throws -> Void
    let failure: @Sendable (any Error) -> Failure
    /// Metin anahtarlarının öneki (ör. `saved.plans`); sonekler `SavedListModel` belgesinde.
    let textPrefix: String
    let maximumNameLength: Int
}

/// Kayıtlı bir listenin durumu: yükleme, yeniden adlandırma ve silme. Yerler, planlar ve son planlar aynı davranışı
/// paylaşır (son planlar adlandırılmaz).
///
/// **Yükleme:** liste daha önce yüklendiyse yenileme sırasında eski liste kalır; yenileme başarısız olursa liste kalır
/// ve kırmızı bildirim çıkar. İlk yükleme başarısızsa hata ve "Tekrar dene".
///
/// **Silme:** kayıt listeden hemen kalkar (iyimser); istek başarısız olursa yerine döner ve kırmızı bildirim çıkar.
/// Kayıt sunucuda zaten yoksa silinmiş sayılır.
///
/// **Yeniden adlandırma:** başarılıysa kayıt güncellenir ve yeşil bildirim çıkar; başarısızsa hata metni döner,
/// düzenleme modalı açık kalır.
///
/// Metinler `<önek>.loadFailed`, `.deleted`, `.deleteFailed`, `.renamed`, `.nameInvalid`, `.notFound`,
/// `.renameFailed` anahtarlarından gelir.
@MainActor
@Observable
final class SavedListModel<Item: Identifiable & Equatable & Sendable> where Item.ID: Sendable {
    enum State: Equatable {
        case loading
        case loaded([Item])
        case failed
    }

    private(set) var state = State.loading
    var toast: StatusToast?

    @ObservationIgnored private let source: SavedListSource<Item>

    init(source: SavedListSource<Item>) {
        self.source = source
    }

    var items: [Item] {
        if case .loaded(let items) = state { return items }
        return []
    }

    func load() async {
        let hadList = if case .loaded = state { true } else { false }
        if !hadList { state = .loading }
        do {
            state = .loaded(try await source.items())
        } catch {
            if hadList {
                toast = .error(text("loadFailed"))
            } else {
                state = .failed
            }
        }
    }

    func delete(_ item: Item) async {
        guard let index = items.firstIndex(of: item) else { return }
        var remaining = items
        remaining.remove(at: index)
        state = .loaded(remaining)
        do {
            try await source.delete(item.id)
            toast = .success(text("deleted"))
        } catch {
            guard source.failure(error) != .notFound else {
                toast = .success(text("deleted"))
                return
            }
            var restored = items
            restored.insert(item, at: min(index, restored.count))
            state = .loaded(restored)
            toast = .error(text("deleteFailed"))
        }
    }

    /// - Returns: Başarısızsa düzenleme modalında gösterilecek hata metni; başarılıysa `nil`.
    func rename(_ item: Item, to name: String) async -> String? {
        guard let rename = source.rename else { return nil }
        do {
            let renamed = try await rename(item.id, name)
            state = .loaded(items.map { $0.id == renamed.id ? renamed : $0 })
            toast = .success(text("renamed"))
            return nil
        } catch {
            switch source.failure(error) {
            case .invalidName:
                return SavedText.format("\(source.textPrefix).nameInvalid", source.maximumNameLength)
            case .notFound:
                state = .loaded(items.filter { $0.id != item.id })
                return text("notFound")
            case .other:
                return text("renameFailed")
            }
        }
    }

    private func text(_ suffix: String) -> String {
        SavedText.localized("\(source.textPrefix).\(suffix)")
    }
}
