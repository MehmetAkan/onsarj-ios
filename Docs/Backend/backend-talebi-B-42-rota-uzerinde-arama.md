# B-42 · Navigasyonda kalan rota üzerinde yer arama (taslak, 2026-12-25)

**Durum:** Taslak, backend'e iletilmeye hazır.
**Öncelik:** B-42a **P1** (küçük, mobil ilk aşamayı açar) · B-42b **P1** (asıl iş).
**Tür:** `PlaceCategory`'ye yeni değerler (B-42a) + yeni uç nokta (B-42b).
**Dayanak:** sözleşme `onsarj-api.json`, `info.version` **1.5.0**.

İki parça birbirinden bağımsız teslim edilebilir. Mobil taraf B-42a gelince ilk aşamayı mevcut
`GET /places/categories/{category}` ile çıkarır; B-42b gelince rota farkında aramaya geçer.

---

## 0. B-42a · Yakıt kategorisi (küçük, önce)

- **Uç nokta / şema:** `GET /places/categories/{category}`, `PlaceCategory`.
- **Mevcut durum:** `PlaceCategory` = `restaurant`, `cafe`, `mosque`, `market`, `pharmacy`, `atm`, `hotel`. Yakıt
  istasyonu yok; sürücünün yolda en çok aradığı tür bu.
- **Beklenen:** `PlaceCategory`'ye **`fuel`** eklensin (Mapbox'ta `gas_station` kanonik kategorisine eşlenir; bu kimlik
  Mapbox belgesindeki örneklerde geçiyor). Yanıt şekli değişmez (`Place`, koordinatlı, `distance_m`).
- **Doğrulama isteği:** Mevcut yedi değerin Mapbox'ta hangi kanonik kategoriye eşlendiği belgeye yazılsın
  (`/search/searchbox/v1/list/category` ile doğrulanabilir). Özellikle `market` (süpermarket mi, bakkal mı) ve
  `mosque`.
- **İsteğe bağlı:** yanıtta `brand` (biliniyorsa marka adı, yoksa `null`). Haritada "Shell", "Opet" gibi kısa ad
  göstermek için kullanılır.

## B-42b · Kalan rota üzerinde arama

## 1. Sorun

Sürücü navigasyondayken yakıt almak istedi ve aramaya "shell" yazdı. Sonuçlar kart listesi olarak geldi, ama hangisinin
önünde, hangisinin arkada kaldığı ve hangisinin rotasına yakın olduğu anlaşılmadı.

Bunun nedeni şu: navigasyondaki arama bugün `GET /places/suggest` kullanıyor.

- Sıralama yalnızca konuma göre yapılıyor (`longitude`/`latitude`, kuş uçuşu). Rota hesaba katılmıyor.
- Önerilerde koordinat yok, koordinat ancak seçilince `retrieve` ile geliyor. Bu yüzden istemci sonuçları rotaya göre
  süzemiyor, sıralayamıyor ve haritada gösteremiyor.
- Arkada kalan ya da rotadan uzak sonuçlar, öndeki ve yol üstündeki sonuçlarla karışık geliyor.

## 2. İstenen

Bitmemiş bir yolculuğun **kalan rotası** boyunca, sürücünün **önündeki** yerleri arayan bir uç nokta. Sonuçlar
koordinatla gelir, tek istekte kullanılabilir.

### 2.1 Uç nokta

```
GET /journeys/{id}/places-ahead
```

| Parametre | Yer | Zorunlu | Açıklama |
|---|---|---|---|
| `id` | yol | evet | Yolculuk kimliği. |
| `q` | sorgu | `category` yoksa | Serbest metin (marka, ad): `shell`, `opet`. 2–200 karakter. |
| `category` | sorgu | `q` yoksa | `PlaceCategory`. Bu iş için **`fuel`** değeri eklenmeli. `q` ile birlikte verilirse `422`. |
| `longitude`, `latitude` | sorgu | evet | Cihazın **şu anki** konumu. Checkpoint 10–15 sn'de bir geldiği için sunucudaki son konum eski olabilir; "önde/arkada" ayrımı bu konuma göre yapılır. |
| `max_distance_km` | sorgu | hayır | Konumdan itibaren rota boyunca ne kadar ileri bakılacağı. Varsayılan 100, en çok 300. |
| `max_detour_min` | sorgu | hayır | Rotadan izin verilen en çok sapma (dakika). Varsayılan 5, en çok 15. Mapbox'a `time_deviation` olarak geçer. |
| `limit` | sorgu | hayır | 1–25, varsayılan 15. |
| `Accept-Language` | başlık | hayır | Ortak parametre. |

Rota çizgisi istekte **gönderilmez**. Yolculuğun uygulanan planını (`applied-plan`) sunucu zaten biliyor. Bu hem URL
uzunluğu sorununu önler hem de konum geçmişinin istemciden tekrar gönderilmesini engeller.

### 2.2 Yanıt örneği (`200`)

```json
{
  "places": [
    {
      "id": "dXJuOm1ieHBvaTo…",
      "name": "Shell",
      "address": "D-100 Karayolu, Gebze, Kocaeli",
      "category": "fuel",
      "brand": "Shell",
      "longitude": 29.4307,
      "latitude": 40.8021,
      "distance_along_route_m": 12400,
      "route_offset_m": 85
    },
    {
      "id": "dXJuOm1ieHBvaTo…",
      "name": "Shell",
      "address": "TEM Otoyolu, Dilovası, Kocaeli",
      "category": "fuel",
      "brand": "Shell",
      "longitude": 29.5211,
      "latitude": 40.7790,
      "distance_along_route_m": 21950,
      "route_offset_m": 1430
    }
  ],
  "route_basis": {
    "plan_id": "pl_…",
    "searched_until_m": 100000
  }
}
```

| Alan | Açıklama |
|---|---|
| `distance_along_route_m` | Verilen konumun rotaya izdüşümünden, yerin rotaya izdüşümüne kadar **rota boyunca** mesafe. Her zaman `> 0`. |
| `route_offset_m` | Yerin rotaya dik (en kısa) uzaklığı. Sapma süresi değildir. |
| `brand` | Biliniyorsa marka, yoksa `null`. |
| `route_basis.plan_id` | Aramanın yapıldığı plan. İstemcinin elindeki plan farklıysa (yolda yeniden plan) sonuçları yeniden ister. |
| `route_basis.searched_until_m` | Rotanın sonu daha yakındaysa bu değer `max_distance_km`'den küçük olur. |

Liste `distance_along_route_m` küçükten büyüğe sıralı döner. `id` yalnızca `GET /places/details` için kullanılır,
saklanmaz (K-29 saklama kuralı aynen geçerli: sonuçlar cihazda kalıcı tutulmaz).

### 2.3 Kalan rota ve arkada kalanlar

- **Kalan rota:** uygulanan planın geometrisi, verilen konumun rotaya izdüşümünden başlar ve `max_distance_km` ya da
  hedef (hangisi önce gelirse) noktasında biter. Mapbox'a yalnızca bu parça gönderilir.
- **Arkada kalanlar dönmez:** izdüşümü konumun gerisine düşen yer (`distance_along_route_m <= 0`) listeden çıkarılır.
  Mapbox'ın isokron araması rotanın başındaki yerleri de getirebilir; bu süzme sunucuda yapılır.
- **Konum rotadan uzaksa** (ör. 300 m'den fazla; sürücü yoldan çıkmış, yeniden rota henüz gelmemiş): `409
  off_route` dönsün. İstemci "Rotaya dönünce yeniden deneyin" der. Eşik backend'in önerisine açıktır.
- **Bitmiş ya da başkasının yolculuğu:** `404 not_found`.
- **Sonuç yok:** `200` ve boş `places`. Hata değildir.

### 2.4 Hata yanıtları

`401`, `404`, `409 off_route`, `422` (alanlar `fields` içinde), `429`, `503 search_unavailable`. Mevcut `Error` şeması.

## 3. İstemcinin kendisi hesaplayacakları (backend'den istenmez)

- **Sağda / solda:** istemci, yerin rotaya göre hangi yanda kaldığını geometriden hesaplar ve kartta bir ipucu olarak
  gösterir. Bölünmüş yolda karşı yöndeki şeritten girilemeyebileceği için "girilebilir" gibi bir iddia taşımaz.
- **"12 km ileride":** `distance_along_route_m`'den gösterilir; sürüş sırasında istemci kendi ilerlemesiyle günceller.

## 4. Backend'in Mapbox'ta doğrulaması gerekenler

1. **Rota boyunca arama hangi uç noktada var?** Search Box belgesinde `sar_type=isochrone`, `route`,
   `route_geometry` (`polyline` / `polyline6`) ve `time_deviation` parametreleri `/category` için tanımlı. Marka araması
   (`q=shell`) için `/forward`'ın ya da `/suggest`'in bu parametreleri kabul edip etmediği doğrulanmalı. Kabul etmiyorsa
   önerimiz: `/category/fuel` + rota, sonuçları `brand`/ad ile sunucuda süzmek.
2. **`route` için uzunluk sınırı:** 100–300 km'lik geometrinin kaç noktaya sadeleştirilmesi gerektiği ve GET isteği
   sınırı.
3. **Sonuç başına sapma süresi dönüyor mu?** Bildiğimiz kadarıyla dönmüyor; `time_deviation` yalnızca süzgeç. Dönüyorsa
   yanıta `detour_s` eklensin.
4. **Kategori adı:** Mapbox'ın kanonik yakıt kategorisi (`gas_station` vb.) ve elektrikli araç için şarj istasyonlarının
   bu sonuçlara karışmaması (şarj istasyonları zaten `/stations` üzerinden geliyor).
5. **Ülke sınırı:** `/places/suggest`'teki `country=tr` kuralı burada da geçerli mi, rota sınırı aşınca ne olur?

## 5. Fiyatlandırma sorusu

- Bu uç nokta, arama başına Mapbox'a **bir** istek gönderir; sonuç başına `retrieve` gerekmez.
- Soru: rota boyunca arama (`/category` veya `/forward` + SAR) Mapbox'ta oturum mu, istek başına mı ücretleniyor? Fiyatı
  normal aramadan farklı mı? Ücretsiz kota ne kadar?
- K-29'da Search Box için ayda 500 oturumluk ücretsiz kota ve yayından önce maliyetin yeniden değerlendirilmesi not
  edilmiş. Bu uç nokta o değerlendirmeye dahil edilmeli.
- Önbellek: aynı yolculuk ve kategori için kısa süreli (ör. 1–2 dk, konum aynı parçadaysa) sunucu önbelleği, Mapbox
  koşulları izin veriyorsa istek sayısını azaltır. İzin verip vermediği doğrulanmalı.

## 6. Mobil taraf (bilgi için)

- Navigasyonda arama boşken kategoriler görünür (yakıt, eczane, restoran, kafe, market, ATM, otel, cami). Kategori
  ya da yazılan arama sonuçları liste olarak değil **haritada** gösterilir: rota çizgisi, üzerinde simgeli ve adlı
  pinler; haritada aramanın adı ve temizleme (X) etiketi.
- Pine dokununca alttan yer kartı açılır: ad, ileride kaç km, rotanın hangi yanında (ipucu), "Uğra". Puan ve açık/kapalı
  bilgisi karta dokununca mevcut `GET /places/details` ile gelir (sonuçlar saklanmaz).
- **Yakıt fiyatı** istenmiyor; Mapbox'ta yok, ayrı bir kaynak gerektirir (ileride ayrıca konuşulur).
- B-42b gelene kadar ilk aşama B-42a ve mevcut `/places/categories` ile, istemcide rotaya göre süzülerek çalışır;
  yazılan marka araması ("shell") ancak B-42b ile haritada gösterilebilir.
