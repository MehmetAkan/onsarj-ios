# Yolculuklar (`/journeys`)

**Durum:** İstemci, navigasyon ekranı ve yolda yeniden plan yazıldı (API-8 A, B, C). İstemci `RemoteJourneyRepository`
(`Packages/Services/Sources/TripService`); Debug'da `FixtureJourneyBackend`. Şema: sözleşmede `Journey`,
`JourneyDetail`, `JourneyListItem`, `JourneyState`, `Checkpoint` ([onsarj-api.json](onsarj-api.json), 1.5.0). Yalnızca hesaplı kullanıcıya
açıktır (K-30; misafir `403 registration_required`).

## Uç noktalar

| Yöntem | Yol | Gövde | Yanıt | İstemcide |
|---|---|---|---|---|
| `POST` | `/journeys` | `{ plan_id, replaces_journey_id? }` | `201 Journey` (`created`); aynı plan için aynı yolculuk | Plan sonucunda "Sürüş" (B partisi); `replaces_journey_id` henüz gönderilmiyor |
| `GET` | `/journeys/{id}` | — | `200 JourneyDetail` (`Journey` + `forecast`, 1.5.0) | Uygulama açılınca, bağlantı gelince eşitleme; navigasyonda akış yokken 15 sn'de bir yoklama (`forecast` okunur) |
| `GET` | `/journeys/{id}/events` | — | `text/event-stream`: `journey`, `forecast` (1.5.0) | Navigasyon ekranı ön plandayken (`RemoteJourneyLiveUpdates`) |
| `GET` | `/journeys?status=active` | — | `200 { journeys: [JourneyListItem] }`, en yeni başta | Açılışta yarım kalan navigasyonu bulmak |
| `POST` | `/journeys/{id}/actions` | `{ action, expected_version?, station_id? }` | `200 Journey` | Navigasyon ve durak akışı |
| `POST` | `/journeys/{id}/checkpoints` | `Checkpoint` | `204` | Navigasyonda 12 sn'de bir; konum değişmediyse gönderilmez, batarya gönderilmez (`PositionReporter`) |
| `POST` | `/journeys/{id}/applied-plan` | `{ plan_id }` | `200 Journey` | Yeniden plan navigasyona uygulanınca (C partisi) |
| `GET` | `/journeys/{id}/places-ahead` | — | `200 PlacesAhead` | Navigasyonda yer türüyle arama (Adım 165, [places.md](places.md)) |
| `POST` | `/journeys/{id}/replans` | `{ longitude, latitude, soc_fraction?, via?, destination? }` | `202 Plan` | Navigasyonda: durak atlanınca, şarj bitince, sapma yolu uzatınca, tahmin rezervin altına inince, "Uğra", "Buraya" ve "Rotadan çıkar" (`RemoteRoutePlanner.replan`) |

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
  "ended_at": null,
  "end_reason": null
}
```

**Bitiş nedeni** (`end_reason`, 1.5.0): bitmemiş yolculukta `null`; bitince `completed`, `cancelled`, `replaced` (yerine
`replaces_journey_id` ile yeni yolculuk açıldı) ya da `abandoned` (sunucu kapattı). `replaced` ve `abandoned`'da
`state` `cancelled`'dır. İstemci (`JourneyDTO.endReason`) alanı çözer ve cihazdaki kayıtta saklar; davranışı `state`'e
göre belirler, Domain'e taşımaz. Tanınmayan değer hata sayılmaz.

**Haber alınmayan yolculuk** (1.5.0): `created` ve `navigating` durumunda 12 saat, `at_charger`, `charging` ve
`paused` durumunda 36 saat konum ya da eylem gelmezse sunucu yolculuğu kapatır (`state: cancelled`,
`end_reason: abandoned`). Açılışta (`DriveCoordinator.findResumable`) cihazdaki kayıt sunucuya sorulur; sunucu bitmiş
derse sürdürme sorulmaz, cihazdaki yolculuk kaydı ve plan kopyası silinir. Bağlantı yoksa cihazdaki kayıt geçerlidir
ve sürdürme sorulur (sunucu o arada kapatmış olabilir; bu durumda sonraki eylemler `409 invalid_transition` ile atlanır,
navigasyon cihazda sürer).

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
- **Batarya** (`soc_fraction`, 1.5.0'da isteğe bağlı): yalnızca sürücü verdiyse gönderilir; diğer durumlarda sunucu
  son konumdan ve tahmininden hesaplar. Hesaplayamazsa `422` (`fields.soc_fraction`, `RoutePlanError.batteryRequired`):
  - "Şarj bitti" ve batarya kartı: sürücünün onayladığı değer gönderilir (planın çıkış bataryasıyla gelir, ±5).
  - "Durağı atla": gönderilmez; `422`'de sürüşü kesmeyen batarya kartı açılır (başlangıç değeri durağa planlanan
    varış bataryası), "Planla" bu değerle yineler.
  - "Uğra" ve "Buraya": gönderilmez; `422`'de yer kartı bataryayı sorar, sürücü aynı düğmeyle yineler.
  - "Rotadan çıkar": gönderilmez; `422`'de durak kartı bataryayı sorar, sürücü aynı düğmeyle yineler.
  - Sapma ve rezerv uyarısı (sürücü istemedi): gönderilmez; `422`'de bir kez sessizce uygulamanın tahminiyle (rezervde
    tahminin `current_soc_fraction`'ı, sapmada bulunulan bacaktaki doğrusal ara değer) yinelenir, o da olmazsa mevcut
    planla sürülür.
- **Hesap:** yanıt `202 Plan`; hesap `/plans/{id}` ve olay akışıyla, ilk planlamadaki gibi izlenir. Sonra
  `GET /plans/{id}?geometry=simplified` alınır. Uygulanamaz plan (`feasibility`) hata sayılır.
- **Uygulama:** yeni plan `POST /journeys/{id}/applied-plan` ile etkin plan yapılır. Navigasyon yeni planın başından
  (güncel konumdan) yeniden başlar ve planın cihazdaki kopyası yenilenir.
  - Plan sürücü onaylamadan hiçbir durumda değişmez (proje sahibinin kararı, 2026-12-21). Durak atlama, şarj
    bitişi ve sapmadan (SDK'nın yeni rotası kalan yolu en az 5 km uzatırsa) sonra öneri kartı gösterilir. Kartta yeni
    varış saati, farkı ve şarj durağı sayısı yer alır; seçenekler "Uygula" ve "Şimdiki planla devam". Uygulanınca
    "Plan güncellendi" bildirimi çıkar.
- **Sunucunun yazdığı bekleyen plan:** canlı akışta `pending_plan_id` bizim istemediğimiz bir plan gösterirse plan
  `GET /plans/{id}?geometry=simplified` ile alınır (`JourneyReplanning.pendingPlan`; cihazdaki kopya yazılmaz) ve aynı
  öneri kartında sunulur. Başka bir kart açıksa sunulmaz, sonraki `journey` olayında yeniden denenir; sunulmuş ya da
  reddedilmiş plan bir daha kendiliğinden sunulmaz.
- **Hata:** bağlantı yoksa, hesap uygulanamazsa ya da `409 stale_plan` gelirse sessizce mevcut planla devam edilir
  (CLAUDE.md 5.5). Yeni istek süren hesabı iptal eder (`POST /plans/{id}/cancel`); yalnızca son isteğin sonucu
  kullanılır.

## Ara durağı rotadan çıkarma ("Rotadan çıkar", Adım 145)

Navigasyon haritasında kullanıcının ara durakları numaralıdır (geçilmemişler arasında sırayla, "1" sıradaki); planın
seçtiği şarj durakları numarasızdır. Numaralı durağa dokununca durak kartı açılır. Yeni uç nokta yoktur: durak,
yolda yeniden planla (`/replans`) çıkarılır.

```json
{ "longitude": 30.70, "latitude": 36.88,
  "via": [{ "longitude": 34.6857, "latitude": 37.9667, "name": "Niğde" }] }
```

1. **İstek:** güncel konum; `via` geçilmemiş kullanıcı ara noktalarıdır, çıkarılan durak hariç. `destination` ve
   `soc_fraction` gönderilmez.
2. **Son ara durak çıkarılınca** `via` boş kalır ve alan gönderilmez (yukarıdaki kural). Sözleşme `via` için
   "verilmezse" davranışını yazmıyor; istemci bunu **ara nokta yok** diye okur: `/replans` açıklaması etkin plandan
   yalnızca araç, sürüş profili ve tercihlerin alındığını söyler, "Buraya" da aynı varsayımla `via` göndermez. Bu
   okuma test sunucusunda denenmedi (istek kayıtlı hesap ve açık yolculuk ister). **Backend'e soru:** `via`
   gönderilmeyen `/replans` isteğinde etkin planın ara noktaları bırakılıyor mu? Bırakılmıyorsa istemci
   `via: []` gönderecek biçimde değiştirilmeli.
3. **Batarya ve onay:** "Uğra"daki gibi. `422`'de kart bataryayı sorar; sonuç öneri kartında sunulur, "Uygula" →
   `POST /journeys/{id}/applied-plan`. Plan alınamazsa kart kapanır, "Yeni plan alınamadı" bildirimi çıkar ve
   navigasyon mevcut planla sürer.

## Yolda hedef değiştirme ("Buraya", 1.5.0, Adım 121)

Yolculuk aynı kalır: hedef değişimi yolda yeniden planın (`/replans`) `destination` alanıyla yapılır.

```json
{ "longitude": 30.70, "latitude": 36.88,
  "destination": { "longitude": 33.22, "latitude": 37.18, "name": "Karaman" } }
```

1. **İstek:** güncel konum ve yeni hedef (ad yer kartındaki ad). `via` gönderilmez (önceki ara noktalar bırakılır).
   `soc_fraction` gönderilmez; sunucu planın enerji modelinden tahmin eder. Araç, sürüş profili, tercihler ve bu
   yolculukta kaçınılan istasyonlar etkin plandan sunucuda alınır.
2. **Batarya sorusu:** sunucu tahmin edemezse (`422`, `error.fields` içinde `soc_fraction`; rotadan 30 km'den uzak,
   durak atlanmış ya da şarj sürüyor) istemci `RoutePlanError.batteryRequired` alır. Yer kartı açık kalır, "Batarya
   tahmin edilemedi" yazısı ve "Şarj bitti" kartındaki ±5 satırı çıkar; başlangıç değeri uygulamanın tahminidir
   (bulunulan bacakta ara değer, yoksa planın çıkış bataryası). Sürücü "Buraya"ya yeniden basınca istek bu değerle
   (`soc_fraction`) yinelenir.
3. **Onay:** yeni plan öneri kartında gösterilir (varış farkı yazılmaz, hedef değiştiği için). Sürücü "Uygula" demeden
   plan değişmez. "Uygula" → `POST /journeys/{id}/applied-plan`; navigasyon aynı yolculukla yeni planın başından
   yeniden başlar, "Yeni hedefe yönlendiriliyor" bildirimi çıkar.
4. **Hata:** plan alınamazsa (bağlantı yok, uygulanamaz plan, başka hata) kart kapanır, "Yeni plan alınamadı"
   bildirimi çıkar; plan uygulanamazsa "Yeni hedefe geçilemedi". İki durumda da navigasyon eski planla sürer.

Önceki iki yolculuklu akış (yeni plandan `POST /journeys`, sonra eskisine `cancel`) kaldırıldı; bununla backend'e
sorulan "iki bitmemiş yolculuk aynı anda olabilir mi" sorusu da kapandı (1.5.0: birden çok açık yolculuk hata değildir).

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

## Canlı yolculuk (`/journeys/{id}/events`, 1.5.0, Adım 123)

İstemci: `JourneyLiveUpdating` (`TripService/RemoteJourneyLiveUpdates`); navigasyon ekranında
`NavigationScreenModel+Live`.

- **Akış:** ekran açılınca bağlanılır. Olaylar güncel haldir: `journey` (`Journey`) ve `forecast` (`JourneyForecast`,
  ya da tahmin yoksa `null`). Sunucu bağlantıyı en çok 5 dakikada kapatır; istemci son olay kimliğiyle
  (`Last-Event-ID`) 1 sn sonra yeniden bağlanır. Yolculuk bitince son `journey` olayıyla akış biter; `404`'te de biter.
- **Yoklama:** bağlantı açılamaz, koparsa, `429 too_many_streams` dönerse ya da olay getirmeden 10 sn içinde
  kapanırsa 15 sn'de bir `GET /journeys/{id}` yoklanır; 60 sn sonra akış yeniden denenir. Bağlantı yokken hata
  gösterilmez, yoklama sürer.
- **Arka plan:** uygulama arka plana geçince akış ve yoklama durur (pil ve veri); konum bildirimi ve bekleyen
  eylemler sürer. Ön plana dönünce akış yeniden açılır, ilk olay güncel hali getirir.
- **Tahminin kullanımı:** tahmin etkin plana (`plan_id`) aitse alt şeritte varış saati `destination.eta`, sıradaki
  durağın bataryası o durağın `arrival_soc_fraction`'ıdır (durak `i` → `waypoint_index` `i + 1`; tahminde yoksa planın
  değeri). Tahmin gelmeyince son tahmin 5 dakika kullanılır, sonra planın değerlerine dönülür; değerler bir gelip bir
  gitmez.
- **Rezerv uyarısı:** tahminde kalan bir nokta `below_reserve` ise ve araç rotadaysa (`on_route`) plan başına bir kez
  yolda yeni plan istenir ve öneri kartında sunulur.
- **Uygulama:** sunucudan gelen hiçbir plan sürücüye sorulmadan uygulanmaz (proje sahibinin kararı).

## Durak eylemleri ve duraktan ayrılma (Adım 123)

`arrive_at_charger` şarj durağına varınca, `start_charging` "Şarja başla"da, `finish_charging` (istasyonla) "Şarj
bitti"de, `skip_charger` "Durağı atla"da gider. Sürücü düğmeye basmadan duraktan 300 m uzaklaşırsa durak temkinli
kapatılır (`NavigationScreenModel+Departure`):
- "Şarja başla"ya basılmadıysa şarj edilmemiş sayılır: `skip_charger`.
- Şarj sürüyorsa `finish_charging`. Sözleşmede `finish_charging` batarya taşımaz ve sunucu tahmini durakta planlanan
  seviyeye kadar şarj edildiğini varsayar.
- İki durumda da sürüşü kesmeyen bir kart gerçek bataryayı sorar (başlangıç: planlanan varış bataryası ya da
  sürücünün düzelttiği değer). "Kaydet" değeri konumla birlikte ölçülmüş seviye olarak bildirir
  (`checkpoint.soc_fraction`) ve yolda yeni plan önerisi ister; "Geç" kartı kapatır, sunucu kendi tahminiyle sürer.

## Cihazdaki kayıt (CLAUDE.md 5.5, K-06)

`JourneyLocalStore`, yerel veritabanında (`Storage/LocalDatabase`, GRDB) şunları tutar:
- **Bitmemiş son yolculuk**, sunucu yanıtı biçiminde (`JourneyDTO`). Bağlantı yokken uygulama yeniden açılsa da
  navigasyon buna dayanır. Yolculuk bitince (tamamlanma, iptal) yolculuğun bütün kayıtları silinir.
- **Gönderilemeyen son konum.** Bağlantı yokken konum bildirimi hata vermez. Sunucu yalnızca son konumu tuttuğu için
  biriken kayıtlar değil, yalnızca en son konum saklanır ve bağlantı gelince gönderilir.
- **Konum sıra sayacı.**
- **Gönderilemeyen eylemler** (`journey.pendingActions`, `JourneyActionDTO` dizisi). Sıra her değişince yazılır;
  uygulama kapanıp açılınca navigasyon ekranı sırayı geri alır ve sırayla gönderir. Boş sıra kaydı siler.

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
artar, bitişte `ended_at` ve `end_reason` (durumun adı) yazılır. Haber alınmayan yolculuk her istekten önce
sözleşmedeki sürelerle kapatılır (`end_reason: abandoned`). Konumda yalnızca en büyük sıra numaralı kayıt tutulur; bitmiş yolculukta konum
etkisizdir.

`/replans` plan fixture'ında (`FixtureRoutePlanServer.replanRoutes`): yolculuğun etkin planını hesaplayan isteğin
girdisi alınır; başlangıç gönderilen konum, hedef `destination` (yoksa etkin planın hedefi), ara noktalar `via`,
kalkış şimdi olur. Başlangıç bataryası `soc_fraction`; verilmezse `FixtureReplanBattery` tahmin eder: konum etkin
planın çizgisinden 30 km'den uzaksa `422` (`fields.soc_fraction`), değilse en yakın plan noktasının çıkış (hedefte
varış) bataryası. Hesap ilk planlamadaki gibi yürür ve yeni plan yolculuğun bekleyen planı yapılır. Etkin planı
bulunamayan yolculuk `404`; `soc_fraction` 0…1 dışında ya da 5'ten çok ara nokta `422`. Batarya sorusunu simülatörde
görmek için konum rotadan 30 km'den uzağa alınıp "Buraya"ya basılır.

Canlı akış: `GET /journeys/{id}/events` güncel `journey` ve tahmin varsa `forecast` olayını verip bağlantıyı hemen
kapatır (gerçek sunucu 5 dakika açık tutar); olay kimliği `sürüm.konum sırası`dır ve `Last-Event-ID` güncelse olay
gelmez, istemci yoklamaya geçer. `GET /journeys/{id}` `forecast`'ı da taşır. Tahmin plan fixture'ından
(`FixturePlanForecast`) son konuma göre hesaplanır: konum plan çizgisinden 30 km'den uzaksa tahmin yoktur; bulunulan
bacakta gidilen oran düz çizgi uzaklığıyla bulunur, planın saatleri konumun plandaki zamanı ile şimdi arasındaki fark
kadar kaydırılır. Son konum batarya taşıyorsa kalan noktalar aradaki fark kadar kaydırılır (`soc_source: measured`).
Rezerv sınırı fixture'da %10'dur.

**1.7.0:** akışta üçüncü olay `road_report` (`{action: "upsert", report}` ya da `{action: "remove", id}`, kalan rotanın
ilk 20 km'si). İstemci tanımadığı olayı yok sayıyor; yol bildirimleri bağlanana kadar bir etkisi yok. Yeni uçlar
(`places-ahead`, `road-reports`, `road-reports-ahead`, kapalı `enforcement-ahead`): [api-1.7.0-uyum.md](api-1.7.0-uyum.md).

## Açık noktalar

- **Canlı akışta "güncel değil" gösterimi:** bağlantı yokken tahmin 5 dakika sonra bırakılır ve planın değerlerine
  dönülür; ekranda ayrıca "güncel değil" işareti yok (CLAUDE.md 5.5). Metin ve yer tasarım kararı bekliyor.
- **`on_route: false`:** ayrıca yeniden plan istenmiyor; rotadan sapma SDK'nın yeni rotası kalan yolu 5 km uzatınca
  ele alınıyor. Rezerv uyarısı yalnızca araç rotadayken değerlendiriliyor.
- **Checkpoint'te batarya:** araçtan canlı batarya alınmadığı için `soc_fraction` yalnızca sürücü batarya kartında
  değer kaydedince gönderiliyor; geri kalanında tahmin backend'de konumdan ve plandan yapılıyor.
- **Navigasyon geometrisi:** istemci rotayı planın durak sırasıyla Mapbox Navigation SDK'ya hesaplatır
  (`result.geometry` yalnızca önizleme; `NavigationEngine/NavigationRequest`). SDK yoldan çıkınca durakları koruyarak
  rotayı kendisi yeniler; yol en az 5 km uzarsa şarj planı `/replans` ile yenilenir (öneri olarak).
