import Foundation
import OnsarjDomain

/// Sürücü düğmeye basmadan şarj durağından ayrıldığında yolculuk takılı kalmasın diye durak kapatılır
/// (`checkDeparture`, her konum turunda). Backend duraktan geçildiğini yalnızca eylemlerden anlar.
///
/// Temkinli taraf seçilir: durakta "Şarja başla"ya basılmadıysa şarj edilmemiş sayılır (`skipCharger`); şarj
/// sürüyorsa `finishCharging` gider. `finish_charging` batarya taşımaz ve sunucu tahmini durağın planlanan çıkış
/// seviyesine kadar şarj edildiğini varsayar; bu yüzden iki durumda da sürüşü kesmeyen bir kart sürücüden gerçek
/// bataryayı ister. Başlangıç değeri durağa planlanan **varış** bataryasıdır (sürücü düzelttiyse o değer). Kaydedilen
/// değer konumla, ölçülmüş seviye olarak bildirilir ve yolda yeniden plan önerisi istenir; "Geç" kartı kapatır.
extension NavigationScreenModel {
    /// Durak konumundan bu kadar uzaklaşınca sürücü duraktan ayrılmış sayılır.
    static let departureMeters = 300.0

    /// Konum turunda: açık bir şarj durağı kartı varken araç duraktan uzaklaştıysa durağı kapatır.
    func checkDeparture(at location: GeoCoordinate) async {
        let index: Int
        let charging: Bool
        switch stopState {
        case .none: return
        case .arrivedAtCharger(let stopIndex): (index, charging) = (stopIndex, false)
        case .charging(let stopIndex): (index, charging) = (stopIndex, true)
        }
        guard let stop = stops[safe: index],
            GeoDistance.kilometers(from: stop.coordinate, to: location) * 1000 > Self.departureMeters
        else { return }
        let entered = charging ? batteryOverride : nil
        leaveStop()
        if charging {
            await sync.send(.finishCharging(stationID: stop.station?.id), when: { $0 == .charging })
            await chargeFeedback.ask(about: stop.station)
        } else {
            await sync.send(.skipCharger, when: { $0 == .atCharger })
        }
        if let percent = entered ?? stop.arrivalBatteryPercent {
            batteryCheck = BatteryCheck(reason: .departed, stopIndex: index, percent: percent)
        }
    }

    /// Sorulan bataryayı çubuktan ayarlar; 0…100 dışı değer sınıra çekilir.
    func setCheckedBattery(_ percent: Int) {
        guard batteryCheck != nil else { return }
        batteryCheck?.percent = BatteryLevel(percent: percent).percent
    }

    /// "Kaydet": batarya ölçülmüş seviye olarak bildirilir, yeni plan önerisi istenir.
    func confirmBatteryCheck() async {
        guard let check = batteryCheck else { return }
        batteryCheck = nil
        let battery = BatteryLevel(percent: check.percent)
        await reportBattery(battery)
        await replan(at: check.stopIndex, battery: battery)
    }

    /// "Geç": kart kapanır; sunucu kendi tahmini ile sürer.
    func dismissBatteryCheck() {
        batteryCheck = nil
    }
}

/// Sürücüye sorulan batarya: duraktan düğmeye basmadan ayrıldı ya da durak atlanınca sunucu tahmin edemedi.
struct BatteryCheck: Equatable {
    enum Reason: Equatable {
        /// Düğmeye basmadan duraktan ayrıldı; kart "Kaydet" / "Geç".
        case departed
        /// "Durağı atla"dan sonra sunucu bataryayı tahmin edemedi (`batteryRequired`); kart "Planla" / "Vazgeç".
        case estimateUnavailable
    }

    let reason: Reason
    /// Durak (başlangıç hariç sırayla).
    let stopIndex: Int
    var percent: Int
}
