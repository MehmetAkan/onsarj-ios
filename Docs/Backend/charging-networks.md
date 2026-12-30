# Şarj ağı kataloğu

Yetkili kaynak sözleşmedir: `Docs/Backend/onsarj-api.json` (K-10). Bu belge iOS'un sözleşmeyi nasıl kullandığını
anlatır. API-4'ten (2026-12-13) önceki öneri biçimi (`logoUrl`, `net_*` kimlikleri) kaldırıldı.

İstemci:
- Domain: `ChargingNetworkCatalog`, `ChargingNetwork`.
- `Packages/Services/Sources/StationService`: `RemoteChargingNetworkCatalog`, `StationRequests`;
  `ChargingNetworkDTO` ve `ChargingNetworkMapper` (`StationDTO` hedefi).
- Ekranlar: plan seçeneklerindeki ağ seçici ve tercih edilen/kaçınılan ağ listeleri (`RoutePlanningFeature`),
  yakındaki istasyonlardaki "Ağlar" süzgeci (`StationDetailFeature`).

## Uç nokta

| Yöntem | Yol | Sorgu | Token | Yanıt | iOS |
|---|---|---|---|---|---|
| `GET` | `/charging-networks` | `query` | yok | `200 {networks: [ChargingNetwork]}` | Ağ seçicide arama |
| `GET` | `/charging-networks` | `ids` | yok | `200 {networks: [ChargingNetwork]}` | Kayıtlı tercihlerin adlarını çözmek |

- `query` kırpılır; boşsa gönderilmez ve tüm liste gelir. İstemci yazımdan 300 ms sonra sorar, eski isteği iptal eder.
- `ids` virgülle ayrılır, istek başına en çok 100; daha fazlası 100'lük parçalarla istenir. Bulunmayan kimlik atlanır,
  iOS onu "Bilinmeyen ağ" olarak gösterir.

## Eşleme (`ChargingNetwork` → `ChargingNetwork`)

| Alan | iOS |
|---|---|
| `id` | Zorunlu; tercihlerde saklanan değer |
| `name` | Zorunlu, kırpıldıktan sonra boş olamaz |
| `logo_url` | Geçersizse yok sayılır, hata değildir. 1.7.0: işletmeci izniyle sunulan logolar `GET /brand-logos/{file}` adresinden gelir; adres hazır gelir, süresiz önbelleğe alınabilir |

Tek bir kaydın kimliği veya adı eksikse yanıtın tamamı geçersiz sayılır.

## Kayıtlı tercihlerdeki eski kimlikler

Sözleşmeden önce fixture kimlikleri `net_*` biçimindeydi. Rota tercihleri (`UserDefaultsRoutePreferencesStore`)
okunurken UUID olmayan ağ kimlikleri bir kez silinir ve tercihler yeniden yazılır.

## Fixture

Debug'da `-onsarjBackend fixture` kipinde `FixtureStationBackend` aynı uç noktayı sözleşme biçiminde yanıtlar. 16 ağ
vardır: ZES, Trugo, Shell Recharge, Eşarj, Voltrun, Sharz.net, Astor Şarj, Beefull, Tesla Supercharger, En Yakıt,
Otojet, Aksa Şarj, TotalEnergies, CHARGING TOGETHER SL, WCCC Edgbaston, EDEKA. Kimlikler sabit UUID'lerdir
(`4e0c7a10-0000-4000-8000-0000000000NN`; ZES 01, Trugo 02, Shell 03, Eşarj 04). Dört ağın logosu yerel dosyadır
(`file://`); istasyon fixture'ı ve plan fixture'ı aynı kimlikleri kullanır.
