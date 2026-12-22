# Yolculuklar (`/journeys`)

**Durum:** İstemci, navigasyon ekranı ve yolda yeniden plan yazıldı (API-8 A, B, C). İstemci `RemoteJourneyRepository`
(`Packages/Services/Sources/TripService`); Debug'da `FixtureJourneyBackend`. Şema: sözleşmede `Journey`,
`JourneyListItem`, `JourneyState`, `Checkpoint` ([onsarj-api.json](onsarj-api.json)). Yalnızca hesaplı kullanıcıya
açıktır (K-30; misafir `403 registration_required`).

## Uç noktalar

| Yöntem | Yol | Gövde | Yanıt | İstemcide |
|---|---|---|---|---|
| `POST` | `/journeys` | `{ plan_id }` | `201 Journey` (`created`); aynı plan için aynı yolculuk | Plan sonucunda "Sürüş" (B partisi) |
| `GET` | `/journeys/{id}` | — | `200 Journey` | Uygulama açılınca, bağlantı gelince eşitleme |
| `GET` | `/journeys?status=active` | — | `200 { journeys: [JourneyListItem] }`, en yeni başta | Açılışta yarım kalan navigasyonu bulmak |
| `POST` | `/journeys/{id}/actions` | `{ action, expected_version?, station_id? }` | `200 Journey` | Navigasyon ve durak akışı |
| `POST` | `/journeys/{id}/checkpoints` | `Checkpoint` | `204` | Navigasyonda 12 sn'de bir; konum değişmediyse gönderilmez, batarya gönderilmez (`PositionReporter`) |
| `POST` | `/journeys/{id}/applied-plan` | `{ plan_id }` | `200 Journey` | Yeniden plan navigasyona uygulanınca (C partisi) |
| `POST` | `/journeys/{id}/replans` | `{ longitude, latitude, soc_fraction, via? }` | `202 Plan` | Navigasyonda: durak atlanınca, şarj bitince, sapma yolu uzatınca (`RemoteRoutePlanner.replan`) |

```json
{
  "id": "journey_1",
  "state": "navigating",
  "active_plan_id": "plan_ok",
  "pending_plan_id": null,
  "version": 2,
  "last_checkpoint": {
    "sequence": 1797830000123,
    "recorded_at": "2026-12-21T12:00:00Z",
    "longitude": 30.7,
    "latitude": 36.9,
    "horizontal_accuracy_m": 8,
    "soc_fraction": 0.6
  },
  "created_at": "2026-12-21T11:58:00Z",
  "updated_at": "2026-12-21T12:00:00Z",
  "ended_at": null
}
```

Liste satırı (`JourneyListItem`) bu alanlara `origin_name`, `destination_name`, `distance_m`, `total_duration_s`,
`charge_stop_count` ekler (hepsi `null` olabilir).

**Eylemler ve geçişler** (`JourneyState.applying`, sözleşmedeki tabloyla aynı): `start` created → navigating;
`arrive_at_charger` navigating → at_charger; `start_charging` at_charger → charging; `finish_charging` charging →
navigating; `skip_charger` at_charger → navigating; `pause` navigating/at_charger/charging → paused; `resume` paused →
navigating; `complete` bitmemiş her durum (created hariç) → completed; `cancel` bitmemiş her durum → cancelled.
`station_id` yalnızca `finish_charging` ile gönderilir.

**Konum sıra numarası:** `sequence`, cihazda artan sayaçtır. İstemci her bildirimde
`max(son verilen + 1, şimdiki Unix milisaniyesi)` verir; böylece uygulama silinip yeniden kurulsa da sıra geriye
gitmez ve sunucu yeni kaydı eski sayıp atmaz. Backend'in sayıyı `int64` olarak saklaması gerekir.

## Yolda yeniden plan (`/replans`)

İstemci: `JourneyReplanning` (`RoutePlanningService/RemoteRoutePlanner.replan`), gövde `JourneyReplanDTO`.
Navigasyon ekranında `PlanUpdater` ister ve uygular.

```json
{ "longitude": 32.4932, "latitude": 37.8746, "soc_fraction": 0.4,
  "via": [{ "longitude": 33.215, "latitude": 37.1811, "name": "Karaman" }] }
```

- **İstek:** `POST /journeys/{id}/replans?geometry=none`. Konum sürücünün güncel konumu. `via` henüz geçilmemiş
  kullanıcı ara noktalarıdır (şarj durakları gönderilmez), en çok 5, boşsa alan gönderilmez.
- **Batarya** (`soc_fraction`): araçtan canlı veri alınmadığı için tahmindir.
  - "Şarj bitti": sürücünün onayladığı değer. Planın çıkış bataryasıyla gelir, sürücü ±5 ile düzeltir.
  - "Durağı atla": o durağa planlanan varış bataryası.
  - Sapma: bulunulan bacakta, önceki durağın çıkış bataryasından sıradaki durağın varış bataryasına, gidilen yolla
    doğru orantılı ara değer.
- **Hesap:** yanıt `202 Plan`; hesap `/plans/{id}` ve olay akışıyla, ilk planlamadaki gibi izlenir. Sonra
  `GET /plans/{id}?geometry=simplified` alınır. Uygulanamaz plan (`feasibility`) hata sayılır.
- **Uygulama:** yeni plan `POST /journeys/{id}/applied-plan` ile etkin plan yapılır. Navigasyon yeni planın başından
  (güncel konumdan) yeniden başlar ve planın cihazdaki kopyası yenilenir.
  - Plan sürücü onaylamadan hiçbir durumda değişmez (proje sahibinin kararı, 2026-12-21). Durak atlama, şarj
    bitişi ve sapmadan (SDK'nın yeni rotası kalan yolu en az 5 km uzatırsa) sonra öneri kartı gösterilir. Kartta yeni
    varış saati, farkı ve şarj durağı sayısı yer alır; seçenekler "Uygula" ve "Şimdiki planla devam". Uygulanınca
    "Plan güncellendi" bildirimi çıkar.
- **Hata:** bağlantı yoksa, hesap uygulanamazsa ya da `409 stale_plan` gelirse sessizce mevcut planla devam edilir
  (CLAUDE.md 5.5). Yeni istek süren hesabı iptal eder (`POST /plans/{id}/cancel`); yalnızca son isteğin sonucu
  kullanılır.

## Yolda hedef değiştirme ("Buraya", 2026-12-22)

Proje sahibinin kararı (2026-12-21): hedef değişimi istemcide yapılır; backend'de ayrı bir uç nokta beklenmez.

1. Bulunulan konumdan yeni hedefe `POST /plans` (araç, tercihler ve bu yolculukta kaçınılan istasyonlar etkin planın
   `request`'inden; batarya sapmadaki
   gibi tahmin; kalkış şimdi; ara nokta yok). Sonuç öneri kartında gösterilir, mevcut navigasyon sürer.
2. "Uygula": önce yeni plandan `POST /journeys`; başarılıysa eski yolculuğa `cancel` eylemi gönderilir ve navigasyon
   yeni yolculukla (`start`) yeniden başlar. Yeni yolculuk oluşturulamazsa eski yolculuk iptal edilmez, navigasyon
   eski planla sürer ve "Yeni hedefe geçilemedi" bildirimi çıkar.

**Backend'e soru:** Aynı kullanıcının iki bitmemiş yolculuğu kısa süreliğine aynı anda var olabilir (yeni oluşturulur,
sonra eskisi iptal edilir). Sözleşme (`onsarj-api.json`, `createJourney`) bunu yasaklamıyor: `POST /journeys`'in
belgelenen tek çakışması `409 plan_not_feasible`; `GET /journeys?status=active` ise liste döner. Yine de açıkça
teyit edilmeli; tek etkin yolculuk kuralı varsa hangi kodla döneceği yazılmalı.
Eski yolculuğun `cancel`'ı bağlantı yokken gönderilemezse sunucuda bitmemiş kalır.

## Hata eşlemesi (`JourneyError`)

| Yanıt | Hata |
|---|---|
| `404` | `notFound` |
| `410` | `planExpired` |
| `409 plan_not_feasible` | `planNotFeasible` |
| `409 stale_plan` | `stalePlan` |
| `409 invalid_transition` | `invalidTransition` |
| `409 version_conflict` | `versionConflict` |
| `403 registration_required` | `registrationRequired` |
| Bağlantı yok / zaman aşımı | `offline` |
| Diğerleri (`422` dahil) | `unavailable` |

Geçersiz kayıt (kimlik, bilinen durum, etkin plan, sürüm ya da tarihler eksik) listede atlanır, tek kayıt yanıtında
`unavailable` olur. Kullanıcıya gösterilen metinler navigasyon ekranıyla (B partisi) eklenecek.

## Cihazdaki kayıt (CLAUDE.md 5.5, K-06)

`JourneyLocalStore`, yerel veritabanında (`Storage/LocalDatabase`, GRDB) şunları tutar:
- **Bitmemiş son yolculuk**, sunucu yanıtı biçiminde (`JourneyDTO`). Bağlantı yokken uygulama yeniden açılsa da
  navigasyon buna dayanır. Yolculuk bitince (tamamlanma, iptal) yolculuğun bütün kayıtları silinir.
- **Gönderilemeyen son konum.** Bağlantı yokken konum bildirimi hata vermez. Sunucu yalnızca son konumu tuttuğu için
  biriken kayıtlar değil, yalnızca en son konum saklanır ve bağlantı gelince gönderilir.
- **Konum sıra sayacı.**

**Navigasyon planının kopyası** (`RoutePlanningService/RemoteNavigationPlanStore`). Navigasyon başlarken yolculuğun
planı `GET /plans/{id}?geometry=simplified` ile alınır ve yanıt olduğu gibi (`PlanDTO`) aynı veritabanına yazılır.
Yalnızca son plan tutulur. İstek navigasyonu bekletmez.

Açılışta yarım kalan yolculuk varsa:
1. Plan önce bu kopyadan çözülür; böylece bağlantı yokken de sürer.
2. Bağlantı varsa plan arka planda yeniden alınır ve kopya tazelenir.
3. Kopya yoksa plan backend'den istenir.
4. Plan hiçbir yerden alınamazsa sürdürme sorulmaz.

Etkin yolculuk yoksa kopya silinir.

- **Kimlik:** plan kimliği önerilen planın ya da bir alternatifin `plan_id`'si olabilir (B-03). İstemci yanıtta
  kimliği tutan sonucu seçer: `id` eşitse `result`, değilse `alternatives[].plan_id`.
- **Noktalar:** yanıtın `waypoints`'inden kurulur (şarj durakları dışındakiler; ad ve konum). İstekteki yer bilgisi
  (alt başlık, istasyon) cihazda tutulmaz.
- **Hata eşlemesi:** `404` ve `410` → plan süresi dolmuş (`expired`); bağlantı hatası → `offline`.

## Fixture (`FixtureJourneyBackend`, `#if DEBUG`)

Bellekte, uygulama açık kaldıkça yaşar. Planın varlığı ve uygulanabilirliği dışarıdan verilir (`FixtureJourneyPlan`).
Backend gibi doğrular: bilinmeyen plan ya da yolculuk `404`; uygulanamaz plan `409 plan_not_feasible`; geçersiz geçiş
`409 invalid_transition`; tutmayan `expected_version` `409 version_conflict`; `finish_charging` dışında `station_id`
ya da bilinmeyen eylem `422`; bekleyen olmayan planın uygulanması `409 stale_plan`. Her değişiklikte `version` bir
artar, bitişte `ended_at` yazılır. Konumda yalnızca en büyük sıra numaralı kayıt tutulur; bitmiş yolculukta konum
etkisizdir.

`/replans` plan fixture'ında (`FixtureRoutePlanServer.replanRoutes`): yolculuğun etkin planını hesaplayan isteğin
girdisi alınır; başlangıç gönderilen konum, başlangıç bataryası `soc_fraction`, ara noktalar `via`, kalkış şimdi olur.
Hesap ilk planlamadaki gibi yürür ve yeni plan yolculuğun bekleyen planı yapılır. Etkin planı bulunamayan yolculuk
`404`; `soc_fraction` 0…1 dışında ya da 5'ten çok ara nokta `422`.

## Açık noktalar

- **Canlı güncelleme akışı yok** (K-11: SSE, kopunca yoklama). Önerilen `GET /journeys/{id}/events` ve olayları
  [backend-eksikler.md](backend-eksikler.md) B-26'da; backend yanıt verene kadar iOS'ta `LiveUpdateService` yazılmaz.
- **Checkpoint'te batarya:** araçtan canlı batarya alınmadığı için `soc_fraction` gönderilmiyor; tahmin backend'de
  konumdan ve plandan yapılmalı.
- **Navigasyon geometrisi:** istemci rotayı planın durak sırasıyla Mapbox Navigation SDK'ya hesaplatır
  (`result.geometry` yalnızca önizleme; `NavigationEngine/NavigationRequest`). SDK yoldan çıkınca durakları koruyarak
  rotayı kendisi yeniler; yol en az 5 km uzarsa şarj planı `/replans` ile yenilenir (öneri olarak).
- **Yeniden planda batarya tahmini:** istemcinin plan üzerinden yaptığı ara değer kaba bir tahmindir. Backend son
  checkpoint'lerden daha iyi tahmin yapabiliyorsa `soc_fraction` isteğe bağlı olabilir.
