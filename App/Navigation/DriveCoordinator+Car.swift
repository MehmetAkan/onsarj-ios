import Foundation
import OnsarjDomain

/// Araçtan başlatma (CarPlay 5. adım): telefondaki yolla aynı. Plan seçilir, yolculuk oluşturulur
/// (`POST /journeys`), navigasyon başlar. Telefon ekranı açılmasa da navigasyon sürer; telefon açık sayfalarını
/// kapatıp navigasyon ekranını gösterir (`carStarts`).
extension DriveCoordinator {
    /// Araçta "Başlat": yolculuk oluşturulamazsa (bağlantı yok, plan süresi dolmuş) `false`. Telefonda yarım kalan
    /// yolculuk sorusu açıksa "Vazgeç" gibi kapanır; o yolculuk bir sonraki açılışta yeniden sorulur.
    func startFromCar(_ plan: RoutePlan, dependencies: AppDependencies) async -> Bool {
        request(plan)
        var started = true
        await presentPending(dependencies: dependencies) { _ in started = false }
        guard started else { return false }
        postponeResumable()
        carStarts += 1
        return true
    }

    /// Araçta yarım kalan yolculuğa "Devam et": telefondaki soruyla aynı iş; soru telefonda da kapanır. Telefonda
    /// soru "Vazgeç"le kapatılmış olsa da araçtaki satır çalışır; navigasyon zaten açıksa bir şey yapmaz.
    func resumeFromCar(_ journey: ResumableJourney, dependencies: AppDependencies) {
        guard screen == nil else { return }
        resume(journey, dependencies: dependencies)
        carStarts += 1
    }
}
