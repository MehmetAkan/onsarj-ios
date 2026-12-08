# Hesap ve oturum

İstemci: `AccountRepository` ve `UserAccount` (Domain), `AccountDTO` / `UpdateAccountRequestDTO` ve `AccountMapper`
(`Packages/Services/Sources/AuthService`). Fixture: `FixtureAccountRepository` ve `FixtureAccountBackend` (yalnızca
Debug). Ekran: Ayarlar → Hesap (`ProfileFeature`).

Giriş akışı (SMS kodu, token alma ve yenileme) bu belgenin kapsamı dışındadır; aşağıdaki uç noktaların hepsi oturum
ister (`Authorization` başlığı), oturum yoksa `401` döner.

## Uç noktalar (öneri)

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `GET` | `/me` | — | `200` Hesap |
| `PATCH` | `/me` | `UpdateAccountRequest` | `200` Hesap |
| `POST` | `/auth/sign-out` | — | `204` |
| `DELETE` | `/me` | — | `204` |

## Hesap yanıtı

```json
{
  "id": "usr_fixture_01",
  "supportId": "3052735",
  "fullName": "Mehmet Yılmaz",
  "phoneNumber": "+905321234567",
  "email": null,
  "createdAt": "2026-09-14T08:30:00Z"
}
```

| Alan | Tip | Zorunlu | Açıklama |
|---|---|---|---|
| `id` | dizge | evet | Hesabın opak kimliği. |
| `supportId` | dizge | evet | Destek ekibine söylenen kısa kimlik; **yalnızca rakam** (`"3052735"`). Ayarlar listesinin altında gösterilir ve kopyalanabilir. Hesap boyunca değişmez. |
| `fullName` | dizge | evet | Ad soyad, 2–60 karakter. |
| `phoneNumber` | dizge | evet | E.164 (`+` ve 8–15 rakam). Giriş kimliğidir; bu uç noktalarla değiştirilemez. |
| `email` | dizge \| `null` | hayır | İsteğe bağlı e-posta. Boş dizge istemcide "yok" sayılır; backend `null` göndermelidir. |
| `createdAt` | dizge | evet | Hesabın oluşturulma zamanı, ISO 8601 UTC. |

Zorunlu bir alan eksik veya biçimi geçersizse istemci kaydı eşleyemez ve Hesap sayfası hata gösterir.

## Hesap güncelleme: `PATCH /me`

Yalnızca gövdedeki alanlar değişir. Yanıt hesabın tamamıdır.

```json
{ "fullName": "Ayşe Kaya" }
```

```json
{ "email": "ayse@example.com" }
```

E-postayı kaldırmak için alan **`null`** gönderilir (alanın gönderilmemesi "değişmez" demektir):

```json
{ "email": null }
```

| Alan | Kural | Hata |
|---|---|---|
| `fullName` | Baştaki ve sondaki boşluklar kırpılır; kırpılmış uzunluk 2–60 karakter. | `422 invalid_value`, `field: "fullName"` |
| `email` | Kırpılır. Boşluk içermez, tek `@`, `@`'den önce en az bir karakter, alan adında başında ve sonunda olmayan en az bir nokta, art arda iki nokta yok. Adresin varlığı denetlenmez. | `422 invalid_value`, `field: "email"` |

Kurallar istemcide Domain sabitleridir (`UserAccount.nameLengthRange`, `UserAccount.isValidEmail`); istemci geçersiz
değeri göndermez, backend yine de aynı kuralları uygular.

## Çıkış: `POST /auth/sign-out`

Cihazın oturumunu (yenileme token'ı) geçersiz kılar. Sonraki istekler `401` alır. İstemci token'ları Keychain'den
siler (giriş akışıyla birlikte gelecek).

## Hesap silme: `DELETE /me`

Hesabı ve hesaba bağlı tüm verileri **kalıcı olarak** siler: hesap bilgileri (ad, telefon, e-posta), araçlar ve sürüş
profilleri, kullanıcının sunucuda saklanan tercihleri. Oturum kapanır; sonraki istekler `401` alır. Geri alınamaz.
İstemci silmeden önce ne silineceğini anlatan bir sayfa ve sistem onayı gösterir.

## Hata kodları

| HTTP | `code` | Ne zaman |
|---|---|---|
| 401 | `unauthorized` | Oturum yok, süresi dolmuş veya kapatılmış (çıkış, silme). İstemci: `AccountRepositoryError.notSignedIn`. |
| 422 | `invalid_value` | `fullName` veya `email` kuralları sağlamıyor (`field` alanı söyler). İstemci: `invalidName` / `invalidEmail`. |

## Fixture davranışı (yalnızca Debug)

- Hesap gömülü JSON'dan okunur; değişiklikler bellektedir, uygulama yeniden açılınca fixture'a döner.
- Çıkış ve silme bellekteki oturumu kapatır: uygulama açık kaldıkça sonraki istekler `notSignedIn` ile reddedilir,
  yeniden açılınca oturum geri gelir. Giriş akışı gelene kadar istemci çıkıştan sonra ana sayfaya döner.
