# Rotalar: ön rota (tahmini rota)

İstemci: `RouteEstimating` (Domain), `RouteEstimateRequestDTO`, `RouteEstimateDTO` ve `RouteEstimateMapper`
(`Packages/Services/Sources/RoutePlanningService`). Fixture: `FixtureRouteEstimator` ve `FixtureRouteBackend`
(yalnızca Debug).

Hedefler ekranında kullanıcı noktaları (başlangıç, ara duraklar, hedef) her değiştirdiğinde istemci ≈300 ms
bekler ve sıralı noktalar arasındaki **ön rotayı** ister; önceki istek iptal edilir. Ön rota haritada "Tahmini
rota" olarak çizilir. **Şarj hesabı içermez:** şarj durakları, batarya tahmini ve alternatifler plan isteğinin
(R2) işidir.

> **Karar verildi — K-28 (2026-12-07): ön rota istemciden doğrudan Mapbox Directions API'den gelir.**
> Kod yalnızca `MapboxKit`'te durur; K-26'ya tek istisnadır. Şarj duraklı EV planı (R2 ve sonrası) backend'den
> gelir. Uygulama zamanı backend bağlantı aşamasıdır; o zamana kadar fixture kalır. Bağlantı aşamasında yalnızca
> `RouteEstimating` uygulaması değişir, ekranlar etkilenmez.
>
> **Backend için sonucu:** aşağıdaki `POST /routes/estimate` önerisi **backend'den istenmez.** İstek ve yanıt
> biçimi, fixture'ın şeklini anlatmak için burada kalır.
>
> Değerlendirilen seçenekler: (1) backend uç noktası (K-26 ile uyumlu; backend'e bir uç nokta ve yönlendirme
> sağlayıcısı entegrasyonu gerektirir) ve (2) doğrudan Mapbox Directions (seçilen; backend işi yok, gecikme daha
> düşük; Directions isteği Mapbox'ta ayrı ücretlendirilir, rota geometrisi R2'deki planla aynı motordan gelmezse
> çizgiler farklı çıkabilir).

## Uç nokta (öneri)

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `POST` | `/routes/estimate` | Sıralı koordinatlar | `200` Ön rota |

`GET` yerine `POST`: nokta sayısı artınca sorgu dizgesi uzar; gövde sınırsızdır.

### İstek

```json
{
  "coordinates": [
    { "latitude": 36.8849, "longitude": 30.7046 },
    { "latitude": 37.1811, "longitude": 33.2150 },
    { "latitude": 37.0662, "longitude": 37.3833 }
  ]
}
```

- Sıra: başlangıç, duraklar, hedef. En az 2 nokta.
- "Benim konumum" istemcide o anki konumla çözülür; backend yalnızca koordinat görür.
- Derece cinsinden (WGS 84), `latitude` -90…90, `longitude` -180…180.

### Yanıt

```json
{
  "geometry": {
    "type": "LineString",
    "coordinates": [[30.7046, 36.8849], [30.8460, 36.9420], [33.2150, 37.1811], [37.3833, 37.0662]]
  },
  "distanceKm": 742.6,
  "durationMinutes": 557
}
```

| Alan | Tür | Açıklama |
|---|---|---|
| `geometry` | GeoJSON `LineString` | Rotanın çizgisi; koordinatlar **`[boylam, enlem]`** sırasıyla (GeoJSON). Üçüncü değer (yükseklik) varsa istemci yok sayar. En az 2 nokta. |
| `distanceKm` | sayı | Toplam yol uzunluğu, km. |
| `durationMinutes` | sayı | Trafiksiz tahmini sürüş süresi, dakika. Şarj süresi içermez. |

- Çizgi istenen ilk noktada başlamalı ve son noktada bitmelidir (istemci uçları birleştirmez).
- Haritada çizilecek ayrıntı yeterlidir; istemci çizgiyi sadeleştirmez. Ülke ölçeğinde birkaç bin nokta beklenir;
  çok büyük yanıtlar için ileride kodlanmış polyline (`polyline6`) konuşulabilir.

### İstemcinin doğrulaması

Eksik alan, `type` değeri `LineString` olmayan geometri, 2'den az nokta, aralık dışı koordinat veya negatif
mesafe/süre yanıtı geçersiz sayar (`RouteEstimateError.invalidResponse`); çizgi çizilmez, ekran hata göstermez.

## Hatalar

| HTTP | `code` | Durum |
|---|---|---|
| 422 | `invalid_value` | 2'den az nokta veya aralık dışı koordinat (`field`: `coordinates`) |
| 422 | `no_route` | Noktalar arasında karayolu rotası yok (ör. ada) |

Gövde [README](README.md#hata-yanıtı)'deki biçimdedir.

## Fixture (Debug)

`FixtureRouteBackend` bu uç noktayı bellekte taklit eder; istemci gerçek yanıttaki gibi istek DTO'sunu JSON'a
kodlar, yanıt JSON'unu `RouteEstimateDTO`'ya çözer ve eşler.

- **Hazır rotalar** (`FixtureRouteGeometryJSON`, gerçek yolların kaba taslağı): Antalya → Gaziantep (kıyı yolu,
  D400), Antalya → Karaman → Gaziantep, Antalya → Ankara. İstenen noktalar duraklarla sırasıyla veya ters sırayla
  25 km içinde örtüşürse o geometri döner.
- **Diğer noktalar:** ardışık noktalar arasında ara noktalı (parça başına 32), hafif kavisli çizgi.
- **Mesafe** çizginin uzunluğu, **süre** 80 km/sa sabit ortalama hızla hesaplanır.
- Değerler örnektir; gerçek rota değildir.

Release derlemesinde ön rota kaynağı hata fırlatır (`RouteEstimateError.unavailable`); Hedefler çizgisiz çalışır.
