# Yer araması

**Durum:** Bağlı (Adım 65, API-5; K-29 ek notu). Sözleşme: `GET /places/suggest`, `GET /places/retrieve/{id}`, şema
`Place` ([onsarj-api.json](onsarj-api.json)); haritada iğneyle seçilen noktanın adresi için `GET /places/reverse`
(Adım 91). İstemci: `PlaceSearching` (Domain), `RemotePlaceSearch`, `PlaceDTO`,
`PlaceMapper` (`Packages/Services/Sources/PlaceService`). Debug'da `-onsarjBackend fixture` ile `FixturePlaceBackend`.
İstemcinin doğrudan Mapbox Search Box'a bağlandığı kod kaldırıldı; tahmini rota (K-28) değişmedi.

## İstekler

| İstek | Parametreler | Yanıt |
|---|---|---|
| `GET /places/suggest` | `q` (2–200), `session_token` (uuid), konum biliniyorsa `longitude`, `latitude` | `200 { places: [Place] }`, koordinatsız |
| `GET /places/retrieve/{id}` | `session_token` | `200 Place`, koordinatlı |
| `GET /places/reverse` | `longitude`, `latitude` (oturum belirteci yok) | `200 Place`: koordinata en yakın adres |

Dil `Accept-Language` ile gider; ikisi de oturumun token'ıyla.

- **Oturum belirteci** istemcide üretilir (UUID): arama sayfası açılınca yenisi; o sayfadaki bütün öneriler ve seçimi
  bitiren `retrieve` aynı belirteci gönderir; başarılı `retrieve`'den sonra yenilenir.
- **Sorgu:** 300 ms beklenir. 2 karakterden kısa sorguda (boşluklar sayılmaz) istek atılmaz, sayfa başlangıç
  halindedir.
- **Eşleme:** kimliği veya adı boş öneri atlanır; satır "ad, adres" (adres boşsa yalnızca ad); `distance_m` km'ye
  çevrilir. Çözülen yerde koordinat yoksa "bulunamadı" sayılır.
- **Hatalar:** `429` ve `503` listede "Arama şu an kullanılamıyor" ve "Tekrar dene"; `Retry-After` süresince istek
  atılmaz. `422` ve bağlantı yokken liste sessizce boş kalır. Seçimde hata olursa satırdaki gösterge kalkar ve kısa
  bir uyarı ("Yer alınamadı") çıkar.
- **Saklama:** sonuçlar cihazda kalıcı saklanmaz; yerler arama geçmişine yazılmaz (geçmişte yalnızca istasyonlar).
- **Ters geocoding** (`PlaceSearching.address(at:)`): kayıt kipinde "Haritada seç" ekranında harita durunca
  400 ms beklenip istenir. Yanıttan yalnızca ad ve adres alınır; kaydedilen koordinat kullanıcının iğnesidir. Adsız
  yanıt ya da `404` "bulunamadı" sayılır; bulunamazsa veya istek başarısızsa (bağlantı yok dahil) nokta "Seçilen
  konum" adıyla, adressiz kaydedilebilir. Sonuç saklanmaz; kayıtlı yer kullanıcının kendi kaydıdır.
- Kategoriler bu adımın kapsamında değil.

## Fixture

`FixturePlaceBackend` sözleşmedeki doğrulamayı uygular (`q` 2–200, `session_token` uuid → aksi `422`), adı veya adresi
sorguyu içeren birkaç örnek yer döner (Gaziantep, Karaman, Ankara, İzmir, Raw Coffe), bilinmeyen kimlikte `404`.
Ters geocoding 25 km içindeki en yakın örnek adresi (Antalya'da üç mahalle ve yukarıdaki yerler) döner; yakında adres
yoksa `404`, koordinat sınır dışıysa `422`.
