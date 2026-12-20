# Kayıtlı yerler (`/me/saved-places`)

**Durum:** Bağlı (API-7c). İstemci `RemoteSavedPlaces` (`Packages/Services/Sources/SavedPlacesService`); Debug'da
`-onsarjBackend fixture` ile `FixtureSavedPlaceBackend`. Şema: sözleşmede `SavedPlace`, `SavedPlaceCreate`,
`SavedPlaceUpdate` ([onsarj-api.json](onsarj-api.json)). Yalnızca hesaplı kullanıcıya açıktır (K-30).

## Uç noktalar

| Yöntem | Yol | Gövde | Yanıt | İstemcide |
|---|---|---|---|---|
| `GET` | `/me/saved-places` | — | `200 { places: [SavedPlace] }`: önce ev ve iş, sonra eklenme sırasıyla | "Kaydedilenler" açılınca |
| `POST` | `/me/saved-places` | `SavedPlaceCreate` | `201 SavedPlace` | Aramada kayıt kipinde yer seçilince ("Ev ekle", "İş ekle", "Yer ekle", "Konumu değiştir") |
| `PATCH` | `/me/saved-places/{id}` | `{ name }` | `200 SavedPlace` | Üç nokta → "Adı düzenle" (yalnızca diğer yerler) |
| `DELETE` | `/me/saved-places/{id}` | — | `204` | Üç nokta → "Sil" (onaylı) |

```json
{
  "id": "place_1",
  "kind": "home",
  "name": "Gaziantep",
  "address": "Türkiye",
  "longitude": 37.3833,
  "latitude": 37.0662,
  "created_at": "2026-12-19T23:00:00Z"
}
```

**İstek:** `kind` `home | work | other`; `name` aramada seçilen yerin adı (kırpılır, 1–80); `address` seçilen yerin alt
satırı (kırpılır, boşsa gönderilmez, en çok 300 karaktere kısaltılır).

## Hata eşlemesi (`SavedPlaceError`)

| Yanıt | Hata | Kullanıcı görür |
|---|---|---|
| `409 saved_places_full` | `listFull` | "Kayıtlı yer sınırı doldu. Yeni yer için bir kaydı silin." |
| `404` | `notFound` | Silmede silinmiş sayılır; adlandırmada "Bu yer artık yok." |
| `422` | `invalidName` | "Ad 1–80 karakter olmalı." |
| `403 registration_required` | `registrationRequired` | Genel kayıt modalı (K-30) |
| Bağlantı yok / zaman aşımı | `offline` | "Bağlantı yok. Yer kaydedilemedi." |
| Diğerleri | `unavailable` | "Yer kaydedilemedi. Tekrar deneyin." |

Geçersiz kayıt (kimlik, bilinen tür, ad, geçerli koordinat ya da tarih eksik) listede atlanır.

## Fixture (`FixtureSavedPlaceBackend`, `#if DEBUG`)

Bellekte, uygulama açık kaldıkça yaşar; boş başlar. Backend gibi doğrular: bilinen tür, ad 1–80, adres ≤ 300, geçerli
koordinat (`422 validation_failed`); en çok 50 kayıt (`409 saved_places_full`); ev ve iş tekildir, yenisi eskisinin
yerini alır ve sınıra takılmaz; bilinmeyen kayıt `404 not_found`.

## Açık noktalar

- **Saklama (K-29):** kaydedilen koordinat ve ad Mapbox Search Box sonucundan gelir ve backend'de kalıcı saklanır;
  hukuki doğrulama [api-inceleme.md](api-inceleme.md) madde 1'de açık (kayıtlı planlarla aynı durum).
- `PATCH` koordinat değiştirmeyi de destekler; istemci ev ve işin konumunu yeni `POST` ile değiştirir (tekil tür,
  eskisinin yerini alır), diğer yerlerde konum değiştirme sunulmaz.
