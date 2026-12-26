# CLAUDE.md — onsarj iOS

Bu dosya, onsarj iOS projesinde çalışan herkes (insan geliştirici veya yapay zekâ asistanı) için
bağlayıcı çalışma sözleşmesidir. Kod yazmadan önce okunur, her oturumda geçerlidir.

**Öncelik sırası (çelişki olursa):**
1. Bu dosyadaki "Çalışma İlkeleri" ve "Sabit Kararlar"
2. `PROGRESS.md` içindeki güncel proje durumu
3. Modül ve mimari kuralları
4. Kod standartları
5. Kişisel tercih

Bu dosyadaki bir kuralı ihlal etmek gerekiyorsa **kod yazılmaz, önce proje sahibine sorulur.**

---

## 1. Proje Tanıtımı

**onsarj**, elektrikli araç sürücüleri için şarj istasyonu bulma, şarj duraklı rota planlama ve
uygulama içi adım adım navigasyon sunan bir iOS uygulamasıdır. Referans alınan ürün
ABRP (A Better Routeplanner).

**Ürünün iki temel ilkesi:**
- **Kullanım kolaylığı** — Kullanıcı sürüş halindedir; her ekran tek bakışta anlaşılmalıdır.
- **Hız** — Harita akıcı, açılış hızlı, etkileşim gecikmesiz olmalıdır.

**Kullanım ortamı:** Uygulama araç içinde, çoğu zaman hareket halinde ve **internet bağlantısının
kesilebildiği** koşullarda kullanılır. Bu, mimarinin her katmanını etkileyen bir gerçektir,
sonradan eklenecek bir özellik değildir.

**Ekip:** 3-4 kişilik iOS ekibi paralel çalışır. Uygulama uzun ömürlü ve sürekli güncel tutulacaktır.

**Kapsam:** iPhone. iPad desteği yoktur. Android ayrı bir native uygulamadır, ortak kod yoktur.

---

## 2. Çalışma İlkeleri (Bağlayıcı)

Bu bölüm dosyanın en önemli kısmıdır.

### 2.1 Adım adım ilerle
- Büyük bir iş tek seferde yapılmaz. Önce plan sunulur, onay alınır, sonra bölüm bölüm uygulanır.
- Her bölüm bittiğinde durulur, sonuç özetlenir ve devam onayı beklenir.
- "Bu arada şunu da ekledim" yaklaşımı kabul edilmez. İstenmeyen değişiklik yapılmaz.

### 2.2 Emin değilsen sor
Aşağıdaki durumlarda **kod yazılmaz, soru sorulur:**
- Mimariyi, modül sınırlarını veya bağımlılık yönünü etkileyen bir karar gerekiyorsa
- Yeni bir üçüncü parti bağımlılık eklenecekse
- Bir veri modeli veya API sözleşmesi değişecekse
- Ürün davranışı belirsizse (kullanıcı ne görmeli, hata durumunda ne olmalı)
- Bu dosyadaki bir kuralla çelişen bir şey yapmak gerekiyorsa
- İki makul çözüm varsa ve seçim geri dönüşü zor sonuçlar doğuruyorsa

Varsayımda bulunulmaz. Varsayım gerekiyorsa açıkça yazılır: "Şunu varsaydım, yanlışsa söyleyin."

### 2.3 Geçici kod yasaktır
- `TODO`, `FIXME`, "şimdilik böyle olsun", sabit kodlanmış (hardcoded) değer, yorum satırına
  alınmış kod bırakılmaz.
- Bir şey eksikse ya tam yapılır ya hiç yapılmaz ve karar defterine yazılır.
- Sahte (mock) veri yalnızca test hedeflerinde, SwiftUI önizlemelerinde ve **K-23'te
  tanımlanan DEBUG fixture'larında** bulunur. Release derlemesinde asla bulunmaz.
- "Sonra düzeltiriz" diye yazılan kod yazılmaz. Sonra hiç gelmez.

### 2.4 Modüler ve sağlam yaz
- Her yeni dosya, ait olduğu modülün içine konur. Modül dışına taşan kod yazılmaz.
- Kopyala-yapıştır ile çoğaltılan mantık kabul edilmez; ortak yere alınır.
- Bir tip 400 satırı, bir fonksiyon 40 satırı geçiyorsa bölünür.
- Büyük ve olgun iOS projelerindeki yerleşik yaklaşımlar örnek alınır; "kendimize özgü" çözüm
  ancak gerekçesi yazıldığında kabul edilir.

### 2.5 PROGRESS.md güncellenir
- Her tamamlanan adımdan sonra `PROGRESS.md` güncellenir.
- Ne yapıldı, hangi dosyalar eklendi/değişti, ne karar verildi, sırada ne var — hepsi yazılır.
- Bu dosya projenin hafızasıdır. Yeni katılan biri sadece bunu okuyarak durumu anlayabilmelidir.

### 2.6 Ajanlara iş devretme

Bu projede kodun önemli bir kısmını yapay zekâ ajanları yazacak. Proje sahipleri planı verir
ve yapıyı denetler. Aşağıdaki kurallar ajanlar için bağlayıcıdır.

**Her görevin başında okunacaklar:** `CLAUDE.md` (bu dosya) ve `PROGRESS.md`. İkisini okumadan
kod yazılmaz. `PROGRESS.md`'nin en üstündeki "Şu an neredeyiz" bölümü, projenin hangi aşamada
olduğunu söyler.

**Asla dokunulmayacaklar:**
- Git: `init`, `pull`, `merge`, dal açma, PR, `main` dalına herhangi bir işlem. Hiçbiri yapılmaz.
  `add`, `commit` ve etkin dala (`main` dışı) `push` yalnızca proje sahibi o görev için açıkça onay verirse
  yapılır (bkz. 2.7).
- `Onsarj.xcodeproj` ve `project.pbxproj`. Proje dosyası yalnızca Xcode arayüzünden değişir.
- `Package.swift` dosyalarındaki **bağımlılık listeleri.** Yeni hedef veya bağımlılık eklemek
  mimari karardır.
- `Config/*.xcconfig` dosyaları.
- `CLAUDE.md` bölüm 9 (Karar Defteri). Kararları yalnızca proje sahipleri yazar.

**Durup soru sorulacak durumlar.** Bunlardan biriyle karşılaşıldığında kod yazılmaz,
ne yapıldığı anlatılır ve soru sorulur:
- Yeni bir üçüncü parti bağımlılık gerekiyorsa
- `OnsarjDomain` içindeki bir model veya protokol değişecekse (iki platformu da etkiler)
- Yeni bir modül veya hedef gerekiyorsa
- Ekranlar arası yeni bir geçiş gerekiyorsa (`AppRouter` ve `Route` değişikliği)
- API sözleşmesinde eksik veya tutarsızlık varsa
- Bekleyen bir karara (bölüm 9.2) dayanan bir noktaya gelinmişse
- Ürün davranışı belirsizse: kullanıcı ne görmeli, hata durumunda ne olmalı, boş durumda ne olmalı
- Bu dosyadaki bir kuralı çiğnemek gerekiyorsa
- İki makul çözüm varsa ve seçim geri dönüşü zor sonuçlar doğuruyorsa

**Görev sonunda `PROGRESS.md` güncellenir.** Yeni kayıt dosyanın **en üstüne**, mevcut
adımların önüne eklenir (birden fazla ajan çalışırken çakışmayı azaltır). Kayıt şu alanları
zorunlu olarak içerir:

| Alan | İçerik |
|---|---|
| Başlık ve tarih | `## Adım N — kısa başlık` + tarih |
| Ne yapıldı | Somut, 3-6 madde. "İyileştirmeler yapıldı" gibi belirsiz ifade kabul edilmez. |
| Dosyalar | Eklenen, değişen ve silinen dosyaların yolları |
| Kararlar | Alınan kararlar ve sorulması gereken açık noktalar, varsa K numarasıyla |
| Doğrulama | Hangi komut çalıştırıldı ve sonucu ne oldu (`verify.sh` kipleri ve süre özet satırı; bkz. 6.7 "Görev sonu doğrulaması") |
| Bilinen eksikler | Yarım kalan veya bilerek yapılmayan şeyler |
| Sıradaki adım | Bir sonraki mantıklı iş |

**Görev sonu raporu.** Ajan işi bitirince şunları söyler: ne yapıldı, hangi dosyalar değişti,
doğrulama sonuçları, kuralla çatıştığı için yapılmayan şeyler, ve proje sahibinin karar vermesi
gereken açık noktalar. Rapor dışında ek iş yapılmaz.

### 2.7 Git işlemleri onaya bağlıdır
- `git pull`, `git merge`, dal (branch) oluşturma, birleştirme isteği (PR) açma ve `main` dalına her türlü işlem
  **yalnızca proje sahibi tarafından yapılır.**
- Asistan yerel dosya değişikliği yapar ve ne değiştiğini bildirir. `commit` ve etkin dala (`main` dışı) `push`
  yalnızca proje sahibi o iş için **açıkça onay verdiğinde** yapılır; onay bir sonraki işe taşınmaz.
  Commit mesajı yapılan adımı (PROGRESS.md adım numarasıyla) anlatır. `main`'e alma proje sahibinin denetimindedir.
- Uzak depoya, CI'ya veya dağıtım ortamlarına hiçbir işlem gönderilmez.

### 2.8 Değişikliğin etkisini bildir
Bir değişiklik yapıldığında şu üç şey söylenir: ne değişti, neden değişti, neyi etkileyebilir.
Özellikle başka modülleri, ekip arkadaşlarının açık çalışmalarını veya API sözleşmesini
etkileyen değişikliklerde bu zorunludur.

### 2.9 Sistem bileşeni önerisi doğrulanır

Hazır bir sistem bileşenini (alt sayfa, gezinme, menü, seçici) önermeden önce davranışı
**hedef sürüm aralığının tamamında** doğrulanır: iOS 17'den güncel sürüme. Doğrulama,
SDK notlarını ve dokümantasyonu okumayı ve simülatörde denemeyi kapsar. Simülatörde deneme
6.7'deki simülatör kuralına göre yapılır: iOS 27 ve alt sürümlerin temsilcisi olarak tek bir
iOS 18 simülatörü; iOS 17 ve 26.x için SDK notları ve dokümantasyon esas alınır.

- "Hazır olan her zaman daha iyi" bir kural değildir. Sistem bileşeni sürümden sürüme
  görünüm değiştirebilir; tasarımımız tam genişlik, belirli kenar boşluğu veya özel hareket
  istiyorsa, sistem bileşeninin buna izin verip vermediği **önce** kontrol edilir.
- Tasarım sürümler arasında birebir aynı görünmek zorundaysa ve sistem bileşeni bunu
  garanti etmiyorsa kendi bileşenimiz değerlendirilir.
- Ajan, bir sistem bileşeninin tasarımla çakıştığını fark ederse durup sorar; çakışmayı
  sessizce kabul etmez veya dolanmaz.

---

## 3. Sabit Kararlar (Tartışmaya Kapalı)

| Konu | Karar |
|---|---|
| Platform yaklaşımı | Tamamen native iOS. React Native, Flutter, KMP kullanılmaz. Ortak kod yoktur. |
| Harita ve navigasyon | Mapbox resmi native SDK'ları. |
| Navigasyon | Uygulama içi adım adım navigasyon. Harici uygulamaya yönlendirme yoktur. |
| CarPlay | **MVP kapsamında.** Kategori: navigasyon. Kendi Mapbox stilimiz araç ekranında görünür. |
| Hesaplama yeri | Rota planlama ve batarya tahmini backend'de. iOS API tüketir, hesaplama yapmaz. |
| Dil | Türkçe ve İngilizce. |
| Cihaz | iPhone. iPad yok. |
| Minimum iOS | iOS 17. |
| Şarj başlatma / ödeme | **Kapsam dışı.** Uygulama içi şarj başlatma ve ödeme yoktur. |
| Premium | MVP'de tüm özellikler ücretsiz. Abonelik Faz 2. |

---

## 4. Teknoloji Kararları

| Alan | Karar | Not |
|---|---|---|
| Dil | Swift 6 araç zinciri | Strict concurrency hedef; Mapbox uyumu ilk sprintte doğrulanır |
| Arayüz | SwiftUI (ana), UIKit (gerektiğinde) | Navigasyon ve CarPlay UIKit tabanlı, SwiftUI'ye köprülenir |
| Durum yönetimi | Observation (`@Observable`) | TCA vb. üçüncü parti mimari çerçeve kullanılmaz |
| Bağımlılık yönetimi | Yalnızca Swift Package Manager | CocoaPods kullanılmaz |
| Modülerlik | Yerel Swift Package'lar | Bölüm 5'teki modül haritasına uyulur |
| Ağ | URLSession + async/await | Harici ağ kütüphanesi eklenmez |
| API istemcisi | Elle yazılan DTO'lar | Kod üretimi yok; her DTO `Docs/Backend/onsarj-api.json`'daki şemaya bağlanır (K-10 ek notu) |
| Oturum | Keychain | Token'lar **yalnızca** Keychain'de |
| Ayarlar | UserDefaults / `@AppStorage` | Tema, birim, dil gibi basit tercihler |
| Yerel önbellek | *Karar bekliyor* (SwiftData / GRDB) | Karar defteri K-06 |
| Çoklu dil | String Catalogs (`.xcstrings`) | Metin kaynağı Android ile ortak |
| Kod kalitesi | SwiftLint + swift-format | İlk günden CI'da zorunlu |
| Test | Swift Testing (birim), XCTest UI, snapshot | Kritik akış: giriş, rota planlama, navigasyon |
| CI/CD | Xcode Cloud (derleme/test/TestFlight) + GitHub Actions (lint) | Karar defteri K-07 |
| Proje dosyası | `.xcodeproj` depoda; üretici araç yok | Karar defteri K-17 |
| Geliştirme ortamı | Kod yazımı VS Code, geri kalanı Xcode | Karar defteri K-18 |
| Performans | MetricKit + Instruments | Açılış süresi ve harita FPS düzenli ölçülür |

**Bağımlılık ekleme kuralı:** Yeni bir üçüncü parti paket, proje sahibinin onayı olmadan
eklenmez. Gerekçe, alternatifler ve bakım durumu yazılı olarak sunulur.

---

## 5. Mimari Kurallar

### 5.1 Katmanlar

```
APP        OnsarjApp (sahneler, bağımlılık kurulumu, yönlendirme) · OnsarjWidgets
   ↓
FEATURE    Ekranlar ve ekran mantığı. Birbirini import etmez.
   ↓
SERVICE / ENGINE    Veri erişimi ve SDK sarmalayıcıları.
   ↓
DOMAIN + CORE    Modeller/protokoller (saf Swift) · Altyapı
```

### 5.2 Modüller

Modüller 5 pakete dağılır. Paket = bir `Package.swift`, modül = o paketin içindeki bir hedef.

**Core paketi:** `OnsarjCore`, `DesignSystem`, `Localization`, `Networking`, `Storage`,
`LocationKit`, `Telemetry`, `PushNotifications`, `LiveActivityModels`

`LiveActivityModels` sıfır bağımlılıklıdır ve widget eklentisiyle paylaşılır.

**Domain paketi:** `OnsarjDomain` — modeller ve servis protokolleri. Saf Swift, hiçbir şeye
bağımlı değil.

**MapboxKit paketi:** `MapEngine`, `NavigationEngine`, `SearchEngine`, `CarPlayKit`

Mapbox SDK bağımlılıkları **yalnızca bu paketin `Package.swift` dosyasında** tanımlıdır.

**Services paketi:** `AuthService`, `VehicleService`, `StationService`, `PlaceService`,
`RoutePlanningService`, `SavedPlacesService`, `CommunityService`, `TripService`,
`LiveUpdateService`, `EntitlementService`

**Features paketi:** `AuthFeature`, `GarageFeature`, `HomeMapFeature`, `SearchFeature`,
`SavedPlacesFeature`, `RoutePlanningFeature`, `NavigationFeature`, `CarPlayFeature`,
`StationDetailFeature`, `PlaceDetailFeature`, `CommunityFeature`, `TripsFeature`, `ProfileFeature`

### 5.3 Bağımlılık kuralları (ihlal edilemez)

1. **Özellik modülleri birbirini import etmez.** Ekranlar arası geçişi App katmanı yönetir.
   Bir özellik "kullanıcı şunu istedi" sinyalini dışarı verir, hedef ekranı kendisi açmaz.
2. **Özellikler servis protokolünü bilir, gerçek uygulamasını bilmez.** Somut servisler yalnızca
   App katmanında bağlanır.
3. **Mapbox yalnızca `MapboxKit` paketi içinde import edilir.** Başka hiçbir modülde Mapbox tipi
   görünmez. `PlaceService` Mapbox Search'e değil `SearchEngine`'e, `CarPlayFeature` Mapbox
   `CarPlayManager`'a değil `CarPlayKit`'e bağlanır.
4. **Mapbox sürümleri tek noktada tanımlanır:** `Packages/MapboxKit/Package.swift`. Maps SDK
   ayrı bir sürümde eklenemez; Maps ve Navigation **her zaman birlikte** yükseltilir.
5. **Navigasyon oturumu tektir.** Yalnızca `NavigationEngine` oluşturur, uygulama boyunca tek
   örnek yaşar. Telefon ekranı ve CarPlay bu oturumu **dinler**, kendi oturumunu açmaz.
   Telefonda başlayan navigasyon araca bağlanınca kesintisiz devam eder ve tersi de geçerlidir.
6. **Domain ve Core hiçbir üst katmanı bilmez.** Döngüsel bağımlılık derleme düzeyinde imkânsızdır.
7. **Bağımlılık enjeksiyonu için kütüphane kullanılmaz.** `init` üzerinden enjeksiyon ve SwiftUI
   Environment yeterlidir.
8. **UIScene tabanlı yaşam döngüsü ilk günden kurulur** (telefon sahnesi + CarPlay sahnesi).
9. **Kod `App/` içinde değil, `Packages/` içinde yaşar.** `App/` hedefi incedir: yalnızca sahneler,
   bağımlılık bağlama (`Composition/`), özellikler arası yönlendirme (`Navigation/`) ve uygulama
   kaynakları bulunur. Hiçbir ekran, hiçbir iş mantığı `App/` içine yazılmaz.
10. **Paket ≠ modül.** 5 paket, ~30 hedef vardır: `Core`, `Domain`, `MapboxKit`, `Services`,
    `Features`. Her modül için ayrı `Package.swift` açılmaz.
11. **PhoneNumberKit yalnızca `PhoneNumbers` hedefinde import edilir** (K-21). Başka hiçbir
    modül kütüphanenin tiplerini görmez; hepsi `PhoneNumbers`'ın kendi tiplerini kullanır.
    Kütüphane ileride değişirse yalnızca o hedef değişir. Mapbox'taki kuralın aynısıdır
    ve SwiftLint tarafından denetlenir.

**Not — bir özelliğin sayfası başka bir özelliğin yığınında açılırken** (proje sahibinin kararı, 2026-12-07;
ilk örnek Ayarlar): Ev sahibi özellik yığınını `NavigationPath` ile tutar ve açılacak sayfayı yalnızca kendi hedef
numaralandırmasıyla bildirir (ör. `SettingsDestination`); diğer özelliği import etmez. Sayfayı sağlayan özellik,
mevcut yığınlı girişinin yanında bir **yığınsız giriş** açar (ör. `GarageHostedFlow`, `RoutePreferencesHostedFlow`):
kendi `NavigationStack`'ini kurmaz, alt sayfalarını ev sahibinin yoluna iter, kökteki geri oku o yoldan kendini çıkarır.
İki giriş aynı alt sayfa görünümlerini ve aynı yönlendirmeyi paylaşır, yalnızca gezinme kabı farklıdır; dışa açık yüzey
bu tek giriş tipidir. `App/` hedef numaralandırmasını görünüme çevirir ve girişe ev sahibinin yolunu ve modalın
tamamını kapatan ("tümünü kapat") kapanışı verir. İç içe `NavigationStack` kurulmaz.

### 5.4 Harita performans kuralı

- Şarj istasyonu pinleri **asla** SwiftUI/UIKit görünümü (view annotation) olarak çizilmez.
  Mapbox stil katmanı kullanılır: GeoJSON kaynağı + symbol layer.
- Kümeleme, Mapbox'ın **kaynak düzeyindeki** kümeleme özelliğiyle yapılır, elle hesaplanmaz.
- Binlerce istasyonda akıcılık tamamen bu kurala bağlıdır. İstisna yoktur.

### 5.5 Çevrimdışı dayanıklılık kuralı

Bağlantı kaybı istisna değil, **beklenen durumdur.**

- Rota planı ve o rotaya ait veriler (şarj durakları, durak istasyon bilgileri, adım listesi)
  navigasyon **başlarken** eksiksiz indirilir ve önbelleğe alınır.
- Bağlantı kesildiğinde navigasyon önbellekteki veriyle **kesintisiz devam eder.**
  Sesli yönlendirme cihazın kendi motoruna (AVSpeechSynthesizer) düşer.
- Canlı güncellemeler (istasyon durumu, batarya tahmini) bağlantı yokken sessizce durur;
  kullanıcıya verinin güncel olmadığı **net biçimde** gösterilir. Uygulama hata ekranına düşmez.
- Bağlantı geri geldiğinde otomatik olarak yeniden eşitlenir.
- Ağ hatası hiçbir zaman çökme veya boş ekranla sonuçlanmaz.
- *Not: Çevrimdışı harita indirme Faz 2'dir. Bu kural, indirilmiş harita olmadan da rota ve
  yönlendirmenin sürmesini kapsar.*

### 5.6 Dosya ve klasör yapısı

Bu yapı bağlayıcıdır. Yeni bir dosya, aşağıdaki ağaçta karşılığı olan klasöre konur.
Karşılığı yoksa kod yazılmaz, önce yapının nereye genişleyeceği kararlaştırılır.

```
onsarj-ios/
├── CLAUDE.md                          çalışma sözleşmesi (bu dosya)
├── PROGRESS.md                        adım adım proje günlüğü
├── README.md                          kurulum ve ilk çalıştırma
├── .gitignore
├── .gitattributes                     .xcodeproj / .xcstrings birleştirme davranışı
├── .swiftlint.yml
├── .swift-format
├── CODEOWNERS                         modül sahiplikleri
├── Onsarj.xcodeproj                   depoda tutulur (K-17)
│
├── App/                               ── UYGULAMA HEDEFİ (ince) ──
│   ├── OnsarjApp.swift
│   ├── AppDelegate.swift              APNs kaydı, cihaz token'ı
│   ├── Scenes/
│   │   ├── PhoneSceneDelegate.swift
│   │   └── CarPlaySceneDelegate.swift
│   ├── Composition/
│   │   ├── AppDependencies.swift      protokol → somut servis bağlama
│   │   └── PreviewDependencies.swift  önizleme ve test için sahteler
│   ├── Navigation/
│   │   ├── AppRouter.swift            özellikler arası TEK geçiş noktası
│   │   ├── Route.swift
│   │   └── DeepLinkHandler.swift      bildirim hedefi → ekran
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   └── PrivacyInfo.xcprivacy
│   └── Support/
│       ├── Info.plist
│       └── Onsarj.entitlements        CarPlay, arka plan modları (location, audio)
│
├── Widgets/                           ── LIVE ACTIVITY EKLENTİSİ ──
│   ├── OnsarjWidgetsBundle.swift
│   ├── NavigationLiveActivity/
│   └── Support/
│       ├── Info.plist
│       └── OnsarjWidgets.entitlements
│
├── Packages/                          ── TÜM KOD BURADA ──
│   ├── Core/
│   │   ├── Package.swift
│   │   ├── Sources/
│   │   │   ├── OnsarjCore/            log, hata tipleri, birim dönüşümü, biçimlendirme
│   │   │   ├── DesignSystem/          token'lar + ortak bileşenler
│   │   │   ├── Localization/
│   │   │   │   └── Resources/Localizable.xcstrings
│   │   │   ├── Networking/
│   │   │   │   ├── (sözleşme burada değil: Docs/Backend/onsarj-api.json, K-10 ek notu)
│   │   │   │   └── Middleware/        token ekleme, yenileme, tekrar deneme, log
│   │   │   ├── Storage/               Keychain · SwiftData · UserDefaults
│   │   │   ├── LocationKit/           izin akışı, konum akışı, arka plan yapılandırması
│   │   │   ├── Telemetry/             protokol; adaptör K-12/K-13 sonrası
│   │   │   ├── PushNotifications/     APNs kaydı, yük çözümleme, yönlendirme sinyali
│   │   │   └── LiveActivityModels/    sıfır bağımlılık; widget ile paylaşılır
│   │   └── Tests/
│   │
│   ├── Domain/
│   │   ├── Package.swift
│   │   ├── Sources/OnsarjDomain/
│   │   │   ├── Models/                Vehicle, Station, RoutePlan, Trip, Place...
│   │   │   └── Protocols/             VehicleRepository, RoutePlanner, PlaceProvider...
│   │   └── Tests/
│   │
│   ├── MapboxKit/                     ← Mapbox SDK SADECE burada tanımlı
│   │   ├── Package.swift
│   │   ├── Sources/
│   │   │   ├── MapEngine/             stiller, istasyon katmanı, kümeleme, kamera
│   │   │   ├── NavigationEngine/      TEK navigasyon oturumu, ses, mola modu
│   │   │   ├── SearchEngine/          Mapbox Search sarmalayıcısı
│   │   │   └── CarPlayKit/            CarPlayManager, araç ekranı haritası
│   │   └── Tests/
│   │
│   ├── Services/
│   │   ├── Package.swift
│   │   ├── Sources/                   AuthService · VehicleService · StationService
│   │   │                              PlaceService · RoutePlanningService
│   │   │                              SavedPlacesService · CommunityService
│   │   │                              TripService · LiveUpdateService
│   │   │                              EntitlementService
│   │   └── Tests/
│   │
│   └── Features/
│       ├── Package.swift
│       ├── Sources/                   AuthFeature · GarageFeature · HomeMapFeature
│       │                              SearchFeature · SavedPlacesFeature
│       │                              RoutePlanningFeature · NavigationFeature
│       │                              CarPlayFeature · StationDetailFeature
│       │                              PlaceDetailFeature · CommunityFeature
│       │                              TripsFeature · ProfileFeature
│       └── Tests/
│
├── Config/                            tüm derleme ayarları (Xcode arayüzünde DEĞİL)
│   ├── Base.xcconfig
│   ├── Debug.xcconfig
│   ├── Release.xcconfig
│   └── Secrets.xcconfig.template      gerçek dosya .gitignore'da
│                                      (Staging.xcconfig K-20 ile ertelendi)
│
├── Tooling/Scripts/
│   ├── bootstrap.sh                   yeni geliştirici kurulumu
│   ├── verify.sh                      görev sonu doğrulaması: quick / tests / ui (6.7)
│   └── verify-ios.sh                  tek paketi iOS için ayrı derleme (K-18)
│
├── ci_scripts/                        Xcode Cloud (kökte olmak ZORUNDA)
│   ├── ci_post_clone.sh               Mapbox token → .netrc, SwiftLint kurulumu
│   └── ci_pre_xcodebuild.sh
│
├── .github/workflows/
│   └── lint.yml                       Linux; SwiftLint + swift-format
│
└── Docs/
    ├── Architecture.md
    ├── Backend/                       backend'e iletilecek sözleşme notları (K-26): uç noktalar, JSON, doğrulama
    ├── Design/                        onaylanmış tasarım referansları (ör. pin-taslak.png)
    └── Decisions/                     ADR-0001-....md (kararların gerekçeleri)
```

**Bir özellik modülünün içi** (örnek: `Packages/Features/Sources/StationDetailFeature/`):

```
StationDetailFeature/
├── StationDetailView.swift            ekranın kökü
├── StationDetailModel.swift           @Observable durum nesnesi
├── Components/                        ekrana özel alt görünümler
└── Resources/                         varsa modüle özel kaynaklar
```

**Yapıya dair kurallar:**

1. `App/` ve `Widgets/` **senkronize klasör** olarak tanımlanır (Xcode 16 özelliği). Böylece
   dosya eklemek `project.pbxproj`'u değiştirmez ve K-17'nin dayandığı varsayım korunur.
2. Derleme ayarı **hiçbir zaman** Xcode arayüzünden değiştirilmez; yalnızca `Config/*.xcconfig`
   düzenlenir. Arayüzden yapılan ayar proje dosyasına gömülür ve denetlenemez hale gelir.
3. Gizli anahtarlar: Mapbox **genel** erişim token'ı `Secrets.xcconfig` üzerinden gelir
   (`.gitignore`'da); Mapbox **gizli indirme** token'ı geliştirici makinesindeki `~/.netrc`
   dosyasında durur, CI'da `ci_post_clone.sh` tarafından oluşturulur. İkisi de depoya girmez.
4. Yeni modül eklemek = ilgili `Package.swift` içine hedef ve ürün tanımı yazmak. Yeni paket
   açmak, proje sahibinin onayını gerektirir.
5. `Package.swift` dosyalarındaki bağımlılık listeleri mimari kuralların denetleyicisidir.
   Bağımlılık orada yazılı değilse import derleme hatası verir. Bu listeler gevşetilmez.
6. **Boş modülün yer tutucusu yalnızca yorum satırıdır.** SPM her hedefte en az bir `.swift`
   dosyası ister; bu dosya sembol içermez. Modül adıyla aynı adda boş tip (`public enum
   OnsarjCore {}`) tanımlanmaz — modül adıyla çakışır ve nitelikli ad yazarken karışıklık
   yaratır. Modüle ilk gerçek tip eklendiğinde yer tutucu dosya silinir.
7. **`Telemetry` modülüne SDK eklenmez** (K-19). SDK yalnızca `TelemetryAdapters` hedefinde
   bulunur ve yalnızca `App/Composition/` oradan bağlar.

---

## 6. Kod Standartları

### 6.1 Genel
- Swift API Design Guidelines geçerlidir.
- Eşzamanlılık: `async/await` ve aktörler kullanılır. Tamamlama bloğu (completion handler)
  yeni kodda kullanılmaz. Arayüz güncellemeleri `@MainActor` üzerindedir.
- Zorla açma (`!`) kullanılmaz. Tek istisna: derleme zamanında garanti edilen kaynak erişimleri
  ve testler.
- `print` kullanılmaz; `OnsarjCore` içindeki loglama arayüzü (`Log`, `os.Logger` sarmalayıcısı) kullanılır. Token,
  istek/yanıt gövdesi, telefon numarası ve konum asla loglanmaz; ağ isteğinde yalnızca yöntem, yol (sorgu
  parametreleri olmadan), durum kodu, süre ve `X-Request-ID` yazılır. Yol, sözleşmedeki **şablon** olarak yazılır
  (`/places/retrieve/{id}`, `/stations/{id}`, `/me/vehicles/{id}`…); gerçek kimlik yazılmaz. `Log` cihazdaki yerel günlüktür; K-19'daki
  `Telemetry`'den (çökme ve analitik) ayrıdır.
- Erişim seviyesi en dar olacak şekilde yazılır. Modül dışına açılan her tip bilinçli bir karardır.
- Kullanıcıya görünen hiçbir metin koda gömülmez; String Catalog üzerinden gelir.
- Renk, yazı tipi ve boşluk değerleri koda gömülmez; `DesignSystem` token'ları kullanılır.

### 6.5 İki katmanlı renk sistemi

Renkler iki katmandan oluşur ve bu ayrım **derleyici tarafından zorlanır**:

**Katman 1 — Ham palet (`Palette`).** `gray50`–`gray950`, `green50`–`green950`, ayrıca
red, blue, indigo, violet, purple. Temadan bağımsız sabit değerler. Ölçek Tailwind'in
50–950 basamaklandırmasını izler, OKLCH uzayında algısal olarak eşit aralıklıdır.

**Katman 2 — Anlamsal token'lar.** `backgroundPrimary`, `textSecondary`, `actionPrimary`
gibi **işlev** adları taşır, renk adı değil. Her token'ın açık ve koyu tema karşılığı vardır.
Token'lar ihtiyaç doğdukça, ekran tasarlanırken eklenir.

Kurallar:
- Ekranların varsayılan renk kaynağı anlamsal token'dır. Ham basamağa doğrudan başvurmak
  istisnadır; aynı ham basamak birden çok yerde tekrar ediyorsa o renk token olmayı hak
  ediyor demektir.
- Token adı rengi değil işlevi anlatır. Koyu temada yeşil daha açık bir tona kayabilir;
  `green500` adı o zaman yalan söyler, `actionPrimary` söylemez.
- Yeni token eklenirken açık ve koyu tema değerleri **birlikte** tanımlanır. Tek temalı
  token eklenmez.
- Mevcut bir token'ın karşıladığı işlev için ikinci bir ad açılmaz. Eklemeden önce
  `SemanticColors` dosyasına bakılır.

### 6.6 Tipografi ve ölçeklenme

Sistem yazı tipi kullanılır, özel yazı tipi yoktur.

- Metin stilleri `Typography` token'larından gelir. `Font.system(size:)` **kullanılmaz**:
  boyutu sabitler ve kullanıcının yazı boyutu ayarına tepki vermez.
- Token adı işlevi anlatır, puntoyu değil (`font20` değil `sectionTitle`).
- Desteklenen aralık: `xSmall` – `xxxLarge` (iOS'un standart aralığının tamamı).
  Erişilebilirlik kademeleri kapsam dışıdır; uygulama kökünde
  `onsarjDynamicTypeRange()` ile sınırlanır.
- Değişen sayılar (kalan menzil, varış saati, batarya yüzdesi, şarj gücü) `numeric`
  token'larını kullanır. Sabit genişlikli rakamlar, sayı güncellendiğinde metnin
  yatayda zıplamasını önler — sürüş halindeki kullanıcı için kritiktir.

### 6.7 Yerleşim ve test matrisi

- Boşluklar `Spacing`, köşe yarıçapları `Radius` token'larından gelir. Sayı yazılmaz.
- Boşluk ölçeği 4 noktalık ızgaraya oturur; ızgara dışı değer (13, 18, 22) kullanılmaz.
- Dokunulabilir her öğenin dokunma alanı en az `Spacing.minTapTarget` (44pt) olur.
  Görsel boyut daha küçük olabilir, dokunma alanı olamaz.
- Ekran kenar boşluğu her ekranda `Spacing.screenMargin`'dir; ekranlar arası geçişte
  içeriğin yatayda kaymaması buna bağlıdır.
- Boşluklar yazı boyutuyla ölçeklenmez. Bir bileşen gerçekten ihtiyaç duyarsa
  `@ScaledMetric` kullanılır, bu istisnadır.
- Sabit genişlik/yükseklik yazılmaz. Esnek yerleşim kullanılır, görseller
  `maxWidth: .infinity` ile sınırlandırılır, taşabilecek içerik kaydırılabilir olur.
- **Her ekran dört kombinasyonda kontrol edilir:**

| | iPhone SE | iPhone Pro Max |
|---|---|---|
| **Large** (varsayılan) | ✓ | ✓ |
| **xxxLarge** | ✓ | ✓ |

- SE + xxxLarge en zor durumdur; orada bozulmayan ekran sahada da bozulmaz.
- Bir ekran bu matriste doğrulanmadan tamamlanmış sayılmaz.

**Simülatör kuralı** (proje sahibinin kararı, 2026-12-07):
- Asıl test: makinedeki iki iOS 27 simülatörü.
- Alt sürüm denetimi: tek bir iOS 18 simülatörü (standart boyutlu iPhone).
- Başka çalışma ortamı indirilmez; kurulu ortamla tek bir iOS 18 cihazı tutulur. 26.x denetimi yapılmaz.
- UI testleri görev sonunda bir kez koşulur; iOS 18'de yalnızca o görevin ekranları denetlenir.
- Yukarıdaki SE / Pro Max × yazı boyutu matrisi SwiftUI önizlemeleriyle sağlanır, simülatörle değil.

**Görev sonu doğrulaması** (2026-12-07). Görev metninde komut yazmasa da her görevde geçerlidir; eski
"her görevde tüm komutlar" listelerinin yerine geçer:
- Her görevde: `Tooling/Scripts/verify.sh quick` (lint, tek ve artımlı uygulama derlemesi, yalnızca git'te
  değişen paketlerin birim testleri).
- Görev yeni bir ekran ya da akış eklediyse: yalnızca o görevin UI testi, `verify.sh ui <TestSınıfı>`,
  yalnızca iOS 27. Diğer UI testleri koşulmaz.
- Release'de fixture kontrolü yalnızca o görev fixture eklediyse.
- iOS 18 denetimi yalnızca o görevin ekranları için, tek ekran görüntüsüyle.
- Tüm testler (`swift test` tüm paketler + tüm UI testleri) her görevde **koşulmaz**; proje sahibi
  istediğinde ya da push öncesi.
- Raporda `verify.sh`'in süre özet satırı yer alır.

### 6.9 Simgeler

Simgeler `DesignSystem` içindeki `AppIcon` anlamsal adlarından gelir (`.search`, `.settings`,
`.savedPlans`), kaynağından değil. Kaynak, `AppIcon`'un içinde gizlidir:

- **Varsayılan kaynak Tabler Icons'tır** (proje sahibinin kararı, 2026-12-22; önceki varsayılanlar Lucide ve SF Symbols).
  İnce çizgili set, `DesignSystem` asset kataloğunda `Tabler/` klasöründe `tabler-<ad>` şablon SVG'leri olarak durur
  (@tabler/icons, MIT; lisansı Hakkında > Açık kaynak lisansları'nda). Bağımlılık değildir; simgeler elle kopyalanır.
  Şablon olarak işlenir, rengini `Theme` token'ından alır ve `AppIcon` içindeki ölçü kutusuyla yazı boyutuyla büyür.
  Aynı anlama gelen birden çok simge varsa daha modern olanı seçilir (ör. ev için `smart-home`).
- **Çizgi (outline) hali varsayılandır.** Dolu (`-filled`) hal yalnızca proje sahibinin belirlediği yerlerde kullanılır.
- **Tabler'da karşılığı olmayan teknik çizimler** (şarj soketleri) SF Symbols'tan gelir; **marka simgeleri** (yapay
  zekâ simgesi gibi) tasarımcının verdiği SVG'den gelir.
- Ekranlar `Image(systemName:)` veya doğrudan asset adı **yazmaz**; yalnızca `AppIcon`.
  Kaynak ileride değişirse tek dosya değişir.
- **Kullanılan her SF Symbol'ün iOS 17'de var olduğu doğrulanır.** Daha yeni sürüm gerektiren simge
  kullanılmaz; yerine SVG kullanılır (2.9).

### 6.8 Platform koruması ve paket doğrulaması

`swift build` ana makine (macOS) için derler. UIKit orada yoktur, bu yüzden UIKit'e
dokunan kod `swift build` ile doğrulanamaz. İki durum vardır ve karıştırılmaz:

**Platform koruması (`#if canImport(UIKit)`) şu koşulların hepsi sağlanırsa kullanılır:**
- Korunan şey küçük ve yaprak düzeyde bir parçadır (tek bir başlatıcı, tek bir yardımcı).
- Diğer platform için **anlamlı bir karşılık** vardır (ör. `Color(light:dark:)` macOS'ta
  açık değeri döndürür).
- Paketin geri kalanı büyük ölçüde platformdan bağımsızdır, yani koruma sayesinde
  `swift build` ayakta kalır ve günlük geri bildirim hızlı olur.

Örnek: `Core` paketindeki `Color(light:dark:)`.

**Koruma kullanılmaz, paket iOS'a özel kabul edilir:**
- Korunacak şey bir görünüm, bileşen veya özelliğin tamamıysa.
- Diğer platform için anlamlı bir karşılık yoksa.

Bu durumda koruma eklemek, hiç çalıştırılmayan ve hiç test edilmeyen bir kod yolu
biriktirir — bölüm 2.3'ün yasakladığı şeydir. Paket, görev sonunda uygulama derlemesiyle birlikte
`./Tooling/Scripts/verify.sh quick` ile doğrulanır; paketi tek başına denemek gerekirse
`./Tooling/Scripts/verify-ios.sh --package <ad>` kullanılır.

`Features` ve `MapboxKit` doğası gereği iOS'a özeldir; bu paketlerde koruma yazılmaz.

**Üçüncü durum — tüm dosyanın korunması.** Bir tip baştan sona platforma özelse
(`UITypography`, `FormTextField` gibi) dosyanın tamamı `#if canImport(UIKit)` içine
alınabilir. Bu, yasaklanan duruma benzemez: alternatif bir kod yolu üretmez, tip diğer
platformda yalnızca var olmaz. Yasak olan, paylaşılan kodun **içine** serpiştirilen ve
hiç çalıştırılmayan dallar üretilmesidir.

**Ayırma eşiği.** `DesignSystem` bir arayüz modülü olduğu halde, platformdan bağımsız
modüllerle (`Networking`, `PhoneNumbers`, `Storage`) aynı pakette duruyor. Bunun sebebi
`Core` paketinin `swift build` ile macOS'ta derlenebilir kalması ve günlük geri
bildirimin hızlı olması. Tüm dosyası korunan dosya sayısı **beşi geçerse** bu denge
bozulmuş sayılır: `DesignSystem` kendi paketine (`Packages/DesignSystem`) taşınır,
iOS'a özel ilan edilir ve korumalar kaldırılır. O noktada `MapboxKit` ve `Features`
bağımlılıklarını yeni pakete çevirir.

### 6.2 İsimlendirme
- Protokol: `StationRepository` — uygulaması: `RemoteStationRepository`, `CachedStationRepository`
- Görünüm: `StationDetailView` — durum nesnesi: `StationDetailModel`
- Dosya adı, içindeki ana tipin adıyla birebir aynıdır.

### 6.3 Hata yönetimi
- Her özellik alanı kendi hata tipini tanımlar; ham ağ hatası ekrana taşınmaz.
- Kullanıcıya gösterilen hata mesajı ne olduğunu ve ne yapılabileceğini söyler.
- Yeniden denenebilir hatalar için kullanıcıya tekrar deneme imkânı verilir.

### 6.4 Test
- Servis ve motor katmanında iş mantığı birim testiyle korunur.
- Kritik akışlar arayüz testiyle kapsanır: giriş, rota planlama, navigasyon başlatma.
- Test yazılmayan bir hata düzeltmesi tamamlanmış sayılmaz.

---

## 7. Güvenlik ve Gizlilik

- Token'lar yalnızca Keychain'de saklanır. UserDefaults'a asla yazılmaz.
- Token yenileme ağ katmanında otomatik ve **tek noktadan** yapılır.
- Hiçbir gizli anahtar depoya işlenmez.
- Log kayıtlarında telefon numarası, token veya konum verisi yer almaz.
- `PrivacyInfo.xcprivacy` eklenir ve kullanılan SDK'ların manifestleri kontrol edilir.
- KVKK aydınlatma metni ve açık rıza onayları giriş akışında yer alır.
- Konum ve bildirim izinleri, ana harita ilk açıldığında sırayla istenir: önce konum, sonra bildirim. Her izin
  tek düğmeli ("Devam") kendi açıklama sayfasından sonra istenir (proje sahibinin kararı, 2026-12-26).
  Karşılama ve giriş akışında izin istenmez. Reddedilen izin yeniden istenmez; ilgili özellik
  kullanıldığında Ayarlar'a yönlendirilir.
- Navigasyon için "Her zaman" konum izni istenmez; "Uygulamayı kullanırken" izni ve arka plan
  konum güncellemesi yeterlidir.
- Mapbox kaynak gösterimi (attribution) harita üzerinde görünür kalır; kaldırılamaz.

---

## 8. PROGRESS.md Kullanımı

`PROGRESS.md` projenin adım adım günlüğüdür ve **her tamamlanan adımda güncellenir.**

Her kayıt şunları içerir:
- Tarih ve adım numarası
- Ne yapıldı (kısa ve somut)
- Eklenen / değiştirilen dosyalar
- Alınan kararlar (varsa karar defteri numarasıyla)
- Bilinen eksikler
- Sıradaki adım

Kural: Bir adım, `PROGRESS.md` güncellenmeden tamamlanmış sayılmaz.

---

## 9. Karar Defteri

### 9.1 Kesinleşen kararlar

| No | Karar | Tarih |
|---|---|---|
| K-01 | CarPlay **MVP kapsamındadır.** Apple CarPlay yetki (entitlement) başvurusu yapılacaktır. | 2026-09 |
| K-02 | Yer/işletme verisi MVP'de **Mapbox** ile karşılanır. `PlaceProvider` soyutlaması kurulur; sağlayıcı değişimi ekranları etkilemez. Google Places UI Kit kapsam dışıdır, ileride yeniden değerlendirilir. | 2026-09 |
| K-03 | Çevrimdışı dayanıklılık temel gereksinimdir. Bölüm 5.5 geçerlidir. | 2026-09 |
| K-04 | Uygulama içi şarj başlatma ve ödeme **kapsam dışıdır.** İleride gerekirse yeniden ele alınır. | 2026-09 |
| K-05 | Minimum iOS 17. iPad desteği yoktur. | 2026-09 |
| K-07 | CI/CD: Derleme, test ve TestFlight **Xcode Cloud**'da (25 saat/ay, Developer Program'a dahil). SwiftLint ve swift-format kontrolü **GitHub Actions Linux** makinelerinde (macOS çarpanı yok). Mapbox indirme token'ı `ci_scripts/ci_post_clone.sh` içinde ortam değişkeninden `.netrc`'ye yazılır. **Yedek plan:** saatler yetmezse önce 100 saatlik plan, sonra ofiste Mac mini + self-hosted runner. Linux VPS'e iOS CI kurulamaz (macOS yalnızca Apple donanımında çalışır). | 2026-09 |
| K-08 | MVP'de tüm özellikler ücretsizdir. Abonelik Faz 2'dedir. `EntitlementService` protokol olarak şimdiden kurulur. | 2026-09 |
| K-09 | Bildirim: iOS'ta **doğrudan APNs** (.p8, token tabanlı). Firebase SDK projeye girmez. Android FCM kullanır; hedefleme mantığı her iki platform için de backend'dedir. Bildirim yükü yapısal hedef taşır (`tip`, `hedef: {ekran, id}`, benzersiz id) ve ekran isimleri iki platformda aynıdır. Sessiz bildirime kritik iş yüklenmez. **Bağlı not:** K-12/K-13/K-14 için Firebase ailesi seçilirse bu karar yeniden açılır; geçiş `PushNotifications` modülüyle sınırlı kalacak şekilde yazılır. | 2026-09 |
| K-21 | **PhoneNumberKit bağımlılığı onaylandı.** Depo: `github.com/PhoneNumberKit/PhoneNumberKit` — eski `marmelroy/PhoneNumberKit` deposu terk edilmiştir, kullanılmaz. Sürüm `.upToNextMinor(from: "5.0.0")`. **Gerekçe:** uygulama çok ülkede yayınlanacak ve Türkiye'de yabancı numaralı kullanıcılar var; her ülkenin numara uzunluğu, cep ön ekleri, gruplama biçimi ve ulusal ön ek kurallarını elle yönetmek sürdürülemez. Kütüphane Google'ın libphonenumber'ının Swift'e taşınmış hali; Android ekibi de aynı kural kaynağını kullanacağı için üç tarafta aynı numara aynı sonucu verir. **Alternatifler:** (a) kendi kural tablomuz — yalnızca 2-3 ülke hedeflenseydi makuldü, hata riski ve Android'le tutarsızlık yüksek; (b) libphonenumber metadata'sından betikle üretim — bağımlılık yok ama betiğin bakımı bize kalırdı. **Bakım durumu:** 5.0.0 Mayıs 2026'da çıktı, son yayın 5.0.12 (Ekim 2026); iki ayda beş sürüm, aktif. Eski depo 4.3.0'da donduruldu ve metadata güncellemesi almıyor. 5.x ayrıca Swift 6 için `Sendable` uyumları içeriyor — strict concurrency hedefimizle uyumlu. **Not:** `PhoneNumberTextField` ve ülke seçici 5.0'da ayrı bir `PhoneNumberKitUI` paketine taşındı; giriş alanını kendimiz yazdığımız için o paket çekilmez. **Maliyet:** ~1 MB metadata. **İzolasyon:** kütüphane yalnızca `Packages/Core` içindeki `PhoneNumbers` hedefinde import edilir; başka hiçbir modül onun tiplerini görmez (bkz. 5.3 kural 11). | 2026-10 |
| K-22 | **Alt sayfa kendi bileşenimizdir** (`DesignSystem/Components/DetentSheet`), iOS'un `presentationDetents` yapısı kullanılmaz. **Gerekçe:** iOS 26 ve sonrasında sistem alt sayfası küçük ve orta kademede kenarlardan içeride "yüzen" çiziliyor ve bunu kapatan bir API yok; iOS 17–18'de ise tam genişlik. Tasarım tüm sürümlerde tam genişlik ve birebir aynı görünmek zorunda. **Kapsam:** 3 kademe (küçük: yalnızca arama; orta: varsayılan; büyük: arama açık), hiçbir zaman tamamen kapanmaz, arkadaki harita etkileşime açık kalır, yüzen butonlar yalnızca küçük kademede aşağı iner. **Bilinen riskler** (hepsi görev metninde şartlandı): içerik kaydırması ile sayfa sürüklemesi arasındaki devir, klavye, VoiceOver, Dynamic Type. Önceki öneri (`presentationDetents`) bu kararla geri alındı; gerekçesi iOS 26 davranışının doğrulanmamış olmasıydı (bkz. 2.9). | 2026-11 |
| K-22 ek notu | Kademe sayısı K-25 ile ikiye indi; büyük kademe ve 'arama açık' davranışı kaldırıldı. | 2026-11-14 |
| K-23 | **Backend hazır olana kadar veri JSON fixture'larından gelir; bu uygulamanın her yeri için geçerlidir.** Her servis protokolünün (`OnsarjDomain`) iki uygulaması olur: gerçek (uzak) ve fixture. Fixture uygulaması servis paketindeki `Fixtures/` klasöründeki JSON'u okur ve **yalnızca `#if DEBUG`** altında derlenir; Release'e girmez. JSON'un şekli gelecekteki API yanıtıyla aynı olur: OpenAPI sözleşmesi (K-10) gelince JSON ona göre güncellenir. Fixture da gerçek uygulama gibi önce DTO'ya çözümler, sonra Domain modeline eşler; böylece eşleme kodu baştan çalışır ve API bağlanınca yalnızca depo uygulaması değişir. Fixture/gerçek seçimi `App/Composition` içinde tek yerde yapılır. **Uyarı:** TestFlight dağıtımları Release derlemesidir; ilk dağıtımdan önce backend hazır olmalı ya da fixture'lı bir dağıtım yapılandırması için ayrı karar alınmalı. | 2026-11 |
| K-23 ek notu | Fixture JSON'u kaynak dosyası (resource) olarak değil, `#if DEBUG` ile korunan bir Swift dosyasında dizge sabiti olarak tutulur. **Gerekçe:** SwiftPM kaynak dosyalarını Release derlemesine de paketler ve `Package.swift`'e dokunmayı gerektirir. Klasör adı `Fixtures/` olarak kalır. Fixture, gerçek DTO → Domain eşleme yolundan geçer. | 2026-11-14 |
| K-24 | **Araç verisi ve görselleri backend'den gelir.** Backend araç kaydını ve görsel URL'sini (`imageUrl`) sağlar. Görsel sağlayıcıya (carimage.dev) istemci doğrudan bağlanmaz; sağlayıcı API anahtarı uygulamada bulunmaz. İstemci görseli cihaza kaydeder (disk önbelleği, ayrı görev). Backend hazır olana kadar fixture kullanılır (K-23). **Açık:** Sağlayıcıdan, görsellerin kendi depolamamızda saklanıp kullanıcılara sunulabilmesi için yazılı doğrulama alınacak. | 2026-11-14 |
| K-25 | **Ana sayfa modalı iki kademelidir; arama ayrı bir büyük modaldır.** Ana sayfa alt sayfası (`DetentSheet`) iki kademe taşır: küçük ve orta. Üçüncü (en üst) kademe yoktur. Arama alanına dokunmak sayfayı genişletmez; `HomeMapFeature` `onSearchTapped` kapanışını çağırır ve arama, uygulama katmanında ayrı bir büyük modal olarak `SearchFeature` ile sunulur. Böylece özellikler birbirini import etmez (5.3). | 2026-11-14 |
| K-26 | **Sunucu verisi her zaman backend sözleşmesi üzerinden gelir** (kapalı). Uygulamada yerel olarak saklanmayan her veri (araçlar, sürüş profilleri, kataloglar, istasyonlar, şarj ağları vb.) Domain'deki bir depo protokolü, DTO ve DTO → Domain eşlemesi üzerinden gelir. Backend hazır olana kadar bu protokolleri, backend yanıtı biçimindeki JSON fixture'larla çalışan `#if DEBUG` uygulamalar karşılar (K-23). Yazma işlemleri de backend isteği biçimindeki DTO'larla yapılır; fixture bunları bellekte, bir backend gibi doğrulayıp uygular ve yanıt DTO'su döner. Ekranlar backend'in varlığından habersizdir; bağlanınca yalnızca servis uygulaması değişir. **Açık:** Bağlantı kesildiğinde son alınan verinin kullanılması (çevrimdışı önbellek) ayrıca karara bağlanacak (5.5, K-11). | 2026-11-15 |
| K-26 ek notu | Yeni veya değişen her DTO ve fixture, aynı görevde `Docs/Backend/` altındaki ilgili belgeyi günceller. | 2026-11-15 |
| K-28 | **Tahmini rota Mapbox Directions'tan gelir** (kapalı). Hedefler ekranındaki ön rota (şarj hesabı içermeyen "tahmini rota") istemci tarafından doğrudan Mapbox Directions API'den alınır; kod yalnızca `MapboxKit`'te durur. K-26'ya tek istisnadır. Şarj duraklı EV planı (R2 ve sonrası) backend'den gelir. **Uygulama zamanı:** backend bağlantı aşaması. O zamana kadar fixture kalır. | 2026-12-07 |
| K-29 | **Yer araması Mapbox Search Box'tan gelir** (kapalı). Yer araması istemciden doğrudan Mapbox Search Box REST API'ye (suggest + retrieve, oturum belirteciyle) yapılır; kod yalnızca `MapboxKit/SearchEngine`'de. K-26'ya ikinci istisnadır (K-28 gibi). Şarj istasyonları aramaya backend'den katılır. **Saklama** (Mapbox Product Terms 2026-10-20, 1.9(v), 2.7.2): Search Box sonuçları geçicidir; önbelleğe alınmaz, saklanmaz. Arama geçmişinde yalnızca istasyonlar tutulur. **Açık:** (1) Mapbox'tan, yer geçmişinde `mapbox_id` ve seçilen satır metninin cihazda saklanabilmesi için yazılı doğrulama. (2) Maliyet: ücretsiz kota ayda 500 oturum; yayından önce sağlayıcı ve mimari (istemci / backend üzerinden) yeniden değerlendirilecek. | 2026-12-10 |
| K-29 ek notu | Yer araması artık backend üzerinden yapılır (`/places/suggest`, `/places/retrieve/{id}`; oturum belirteci istemcide üretilir). İstemcinin doğrudan Mapbox Search Box'a bağlandığı kod kaldırıldı. Saklama kuralı aynen geçerli: yer sonuçları cihazda kalıcı saklanmaz (belge: "Sonuçlar cihazda kalıcı saklanmaz"). Tahmini rota için Mapbox Directions (K-28) değişmez. | 2026-12-13 |
| K-17 | `.xcodeproj` **depoda tutulur**, proje üretici araç (Tuist/XcodeGen) kullanılmaz. Gerekçe: Xcode projesinde yalnızca 4 hedef var (uygulama, widget, 2 test); kodun tamamı SPM paketlerinde olduğu için dosya ekleme proje dosyasına dokunmaz; tüm derleme ayarları xcconfig'te durur. **Geçiş eşiği:** şu üçünden biri olursa XcodeGen'e geçilir — proje dosyasında 3 kez git çakışması yaşanması, Xcode hedef sayısının 6'yı geçmesi, ekibin 4 kişiyi aşması. | 2026-09 |
| K-18 | Geliştirme ortamı: **kod yazımı VS Code**, geri kalan her şey **Xcode**. Xcode'da kalanlar: simülatör, gerçek cihaz ve CarPlay testi, kod imzalama ve yetkiler, proje/şema ayarları, Instruments ile performans ölçümü, String Catalog düzenleme. **Doğrulama komutu ayrımı:** `swift build` ana makine (macOS) için derler, `.iOS(.v17)` bildirimi orada sınanmaz. Bu yüzden `swift build` yalnızca platformdan bağımsız modüllerde (`Domain`, `Services`, `Core`'un UIKit kullanmayan kısımları) hızlı geri bildirim aracıdır. UIKit, CarPlay, ActivityKit veya Mapbox kullanan her modülün doğrulaması `xcodebuild -destination 'generic/platform=iOS Simulator'` ile yapılır; komut `Tooling/Scripts/verify-ios.sh` içine sarılır ve elle yazılmaz. **Günlük akış:** kod VS Code'da yazılır, Xcode açık kalır ve ikinci ekranda SwiftUI önizleme kanvası durur; VS Code'da kaydedilen dosyayı Xcode diskten yeniden yükler ve önizleme yenilenir. Hot reload aracı (InjectionNext, HotSwiftUI vb.) **kullanılmaz**: her SwiftUI görünümüne yalnızca geliştirme aracı için satır eklemeyi gerektirir ve bu, bölüm 2.3'teki "üretim kodunda geliştirme artığı bulunmaz" kuralıyla çatışır. | 2026-09 |
| K-10 | OpenAPI sözleşmesi teslim edildi (kapalı). | 2026-12-12 |
| K-10 ek notu | Sözleşme `Docs/Backend/onsarj-api.json` (OpenAPI 3.0.3). Kod üretimi kullanılmaz; DTO'lar elle yazılır ve her biri belgedeki şemaya bağlanır (dosya başında şema adı). | 2026-12-12 |
| K-14 | **Uzaktan yapılandırma ve özellik bayrakları** (kapalı). Kaynak backend'in `GET /app-config` uç noktasıdır (iOS ve Android ortak). iOS'ta `EntitlementService` içinde tutulur; bellekte, son bilinen değer cihazda (gizli bilgi içermez). Kapalı özelliğin arayüzü gösterilmez. Ayrı bir üçüncü parti uzaktan yapılandırma servisi kullanılmaz. **Açık:** `features` ve `limits` anahtar listesi backend belgesinde yok (`Docs/Backend/api-inceleme.md`). | 2026-12-12 |
| K-30 | **Plan için üyelik gerekir** (kapalı). Karar: Uygulama misafir oturumuyla açılır; harita, istasyonlar ve arama misafire açıktır. Rota planı (Hedefler'deki "Plan" ve plan başlatan her yol) yalnızca kayıtlı kullanıcıya açıktır. Misafir "Plan"a bastığında kayıt/giriş modalı açılır; başarılı olunca kaldığı yerden plan başlar. Backend misafire plan izni verse de bu bir ürün kararıdır (proje sahibi). Ayrıca backend herhangi bir istekte `403 registration_required` dönerse aynı modal açılır. Açılış: kayıtlı oturum yoksa ve misafir seçimi yapılmadıysa karşılama ekranı atlanamaz; misafir olarak devam etmenin tek yolu telefon ekranındaki "Misafir olarak devam et" düğmesidir. Seçim cihazda saklanır; çıkış veya hesap silmede sıfırlanır. | 2026-12-12 |
| K-18 ek notu | Görev sonu doğrulaması `Tooling/Scripts/verify.sh` ile yapılır (6.7). `verify-ios.sh` yalnızca bir paketi tek başına denemek için kalır. | 2026-12-07 |

| K-19 | `Telemetry` modülü **yalnızca protokol** barındırır, hiçbir SDK'ya bağlanmaz. K-12/K-13 ile araç seçildiğinde SDK ayrı bir `TelemetryAdapters` hedefine konur ve yalnızca `App/Composition/` oradan bağlar. Aksi halde `Telemetry`'ye bağlı 11 modül dolaylı olarak o SDK'ya bağlanmış olurdu. Telemetry bağımlılığı: tüm servisler + `Networking`. Özelliklere eklenmez; ekran görüntüleme olayları `AppRouter` üzerinden tek noktadan kaydedilir. | 2026-09 |
| K-20 | `Staging.xcconfig` ve staging yapılandırması **ertelendi.** Backend ortam adresleri belli olmadan (K-10) oluşturmak, uydurma değer yazmak anlamına gelirdi. Şimdilik Debug ve Release var; API adresleri ve Mapbox token'ı `Secrets.xcconfig` ile Mapbox adımında gelecek. | 2026-09 |

### 9.2 Bekleyen kararlar

| No | Konu | Ne zaman gerekli | Durum |
|---|---|---|---|
| K-06 | Yerel önbellek: SwiftData mı GRDB mi? | Storage modülü doldurulurken | Açık |
| K-11 | Navigasyon sırasında canlı veri kanalı (sorgulama / WebSocket / push) | LiveUpdateService yazılırken | Backend ile görüşülecek |
| K-12 | Çökme takibi aracı (Sentry / Crashlytics) | Telemetry adaptörü yazılırken | Android ekibiyle ortak |
| K-13 | Analitik aracı | Telemetry adaptörü yazılırken | Android ekibiyle ortak |
| K-15 | Tasarım token'larının ortak kaynağı | DesignSystem doldurulurken | Android ekibiyle ortak |
| K-16 | Çeviri metinlerinin ortak kaynağı | Localization doldurulurken | Android ekibiyle ortak |

**Kural:** Bekleyen bir karar gerektiren noktaya gelindiğinde kod yazılmaz, proje sahibine
sorulur. Karar verildiğinde bu tabloya taşınır ve `PROGRESS.md`'ye işlenir.

---

## 10. İlk Sprintte Doğrulanacaklar

Proje iskeleti kurulduktan sonra küçük bir teknik prototiple şunlar doğrulanır:

- [ ] Özel Mapbox stilinin telefonda ve CarPlay'de görünmesi
- [ ] Telefonda başlatılan navigasyonun CarPlay'e kesintisiz geçmesi
- [ ] Türkçe sesli yönlendirmenin kalitesi (sokak adları, kısaltmalar)
- [ ] Ekran kilitliyken navigasyonun sürmesi
- [ ] Birkaç bin istasyon pininin akıcı gösterimi (stil katmanı + kümeleme)
- [ ] Mapbox SDK'larının Swift 6 strict concurrency ile uyumu
- [ ] Bağlantı kesildiğinde navigasyonun önbellekle devam etmesi