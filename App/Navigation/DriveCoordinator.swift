import Foundation
import Localization
import NavigationFeature
import Observation
import OnsarjCore
import OnsarjDomain

/// "Sürüş" ile navigasyona geçiş: plan sonucunda seçili plan bırakılır, Hedefler kapanınca plandan yolculuk
/// oluşturulur (`POST /journeys`; aynı plan için aynı yolculuk döner) ve navigasyon ekranı tam ekran açılır.
/// Yolculuk oluşturulamazsa (bağlantı yok, plan süresi dolmuş, uygulanamaz) ana haritada kırmızı bildirim çıkar;
/// kullanıcı planı yeniden isteyebilir.
@MainActor
@Observable
final class DriveCoordinator {
    /// Açık navigasyon ekranının durumu; `nil` ise ekran kapalı.
    var screen: NavigationScreenModel?
    /// Açılışta bulunan yarım kalan yolculuk; doluyken "Devam et / Bitir" sorulur.
    var resumable: ResumableJourney?
    /// Açılıştaki yarım kalan yolculuk araması bitti mi; izin açıklama ekranı bunu bekler.
    var hasCheckedResumable = false

    /// Araçtan başlatılan her navigasyonda artar; telefon açık sayfalarını kapatır ve navigasyon ekranını gösterir.
    var carStarts = 0

    /// Sürücü navigasyonu bitirdi (telefonda ya da araçta "Bitir", varışta tamamlama); araç ekranı Planlar listesini
    /// açmak için dinler. Araç bağlı değilken boştur.
    @ObservationIgnored var onEndedByDriver: () -> Void = {}

    @ObservationIgnored private var pendingPlan: RoutePlan?
    @ObservationIgnored private let log = Log(.journeys)

    /// "Sürüş"e dokunuldu; plan, Hedefler kapandıktan sonra açılır (aynı anda iki sayfa sunulamaz).
    func request(_ plan: RoutePlan) {
        pendingPlan = plan
    }

    /// Hedefler kapandı: bekleyen plan varsa yolculuk oluşturulur ve ekran açılır.
    /// - Parameter onFailure: Yolculuk oluşturulamadı; kullanıcıya gösterilecek mesajla.
    func presentPending(dependencies: AppDependencies, onFailure: @escaping (String) -> Void) async {
        guard let plan = pendingPlan else { return }
        pendingPlan = nil
        let journeys = dependencies.journeys
        do {
            let journey = try await journeys.create(from: plan.id)
            open(journey, plan: plan, dependencies: dependencies)
            keepPlan(plan.id, in: dependencies.navigationPlans)
        } catch {
            log.notice("Yolculuk oluşturulamadı: \(error)")
            onFailure(String(localized: "navigation.startFailed", bundle: .onsarj))
        }
    }

    /// Navigasyonu başlatır ve telefonda ekranını açar. Navigasyon ekranın açılmasını beklemez (araçtan başlatma,
    /// kilitli telefon). Yolda yeni plan uygulanınca cihazdaki kopya da yenilenir.
    func open(_ journey: Journey, plan: RoutePlan, dependencies: AppDependencies) {
        let plans = dependencies.navigationPlans
        let config = dependencies.appConfig
        let model = NavigationScreenModel(
            session: dependencies.navigationSession, plan: plan, journey: journey, journeys: dependencies.journeys,
            replanner: dependencies.replanner, liveUpdates: dependencies.journeyLiveUpdates,
            chargeFeedback: dependencies.chargeFeedback,
            isChargeFeedbackEnabled: { await config.currentConfig()?.isEnabled("charge_feedback") ?? false },
            onPlanApplied: { [weak self] applied in self?.keepPlan(applied.id, in: plans) },
            onClose: { [weak self] in self?.screen = nil },
            onEnded: { [weak self] in self?.onEndedByDriver() })
        screen = model
        Task { await model.start() }
    }

    /// Planın kopyası cihaza yazılır (CLAUDE.md 5.5); navigasyon beklemez. Yazılamazsa (bağlantı koptu) yarım kalan
    /// yolculuk açılışta planı backend'den ister.
    private func keepPlan(_ id: RoutePlan.ID, in store: any NavigationPlanStore) {
        Task { [log] in
            do {
                try await store.refreshPlan(id)
            } catch {
                log.notice("Navigasyon planı cihaza yazılamadı: \(error)")
            }
        }
    }
}
