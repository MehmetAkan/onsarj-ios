# Hesap ve oturum

Yetkili kaynak sözleşmedir: `Docs/Backend/onsarj-api.json` (K-10). Bu belge iOS'un sözleşmeyi nasıl kullandığını
anlatır. API-2'den (2026-12-12) önceki öneri biçimi (`supportId`, `fullName`, `POST /auth/sign-out`, camelCase alanlar)
kaldırıldı.

İstemci:
- Domain: `AccountRepository`, `UserAccount`, `PhoneSignIn`, `OtpChallenge`, `PhoneSignInError`, `StoredSession`.
- `Packages/Services/Sources/AuthService`: `RemotePhoneSignIn`, `RemoteAccountRepository`, `SessionManager`,
  `OnboardingChoiceStore`, DTO'lar (`SessionDTO`, `UserDTO`, `PhoneSignInDTOs`) ve `SessionMapper`.
- Ekranlar: `AuthFeature` (karşılama, telefon, kod, ad; `SignInFlow`) ve Ayarlar → Hesap (`ProfileFeature`).

## Uç noktalar

| Yöntem | Yol | Token | Gövde | Yanıt | iOS |
|---|---|---|---|---|---|
| `POST` | `/auth/guest` | yok | — | `201 Session` | Açılışta, saklı oturum yoksa |
| `POST` | `/auth/refresh` | yok | `{refresh_token}` | `200 {tokens}` | `401 invalid_token` alındığında, tek uçuşta |
| `POST` | `/auth/otp/start` | yok | `{phone}` (E.164) | `200 OtpChallenge` | Telefon ekranında "Devam" ve "Kodu tekrar gönder" |
| `POST` | `/auth/otp/verify` | misafir | `{challenge_id, code}` | `200 Session` | Kod ekranı; yeni çift Keychain'e yazılır, eski çift bırakılır |
| `GET` | `/me` | kayıtlı | — | `200 User` | Ayarlar → Hesap |
| `PATCH` | `/me` | kayıtlı | `{full_name}` | `200 User` | Ad adımı ve Ayarlar → Profili düzenle |
| `POST` | `/auth/logout` | kayıtlı | — | `204` | Ayarlar → Çıkış yap |
| `DELETE` | `/me` | kayıtlı | — | `204` | Hesap → Hesabı sil |
| `GET` | `/me/consents` | misafir/kayıtlı | — | `200 {consents: [Consent]}` | Açılışta "Şartlar güncellendi" denetimi; Gizlilik ve veri |
| `PUT` | `/me/consents` | misafir/kayıtlı | `{kind, version, accepted}` | `200 Consent` | Ad adımı, "Şartlar güncellendi", pazarlama izni |

`locale` alanı `PATCH /me` ile gönderilmez; dil `Accept-Language` başlığıyla gider.

## Akış (K-30)

1. Telefon ekranı numarayı libphonenumber kurallarıyla (`PhoneNumbers`, K-21) geçerli sayınca "Devam" açılır;
   `otp/start` çağrılır. `challenge_id`, `expires_in_s` ve `resend_after_s` yalnızca bellekte tutulur.
2. Kod ekranının tekrar gönderme sayacı `resend_after_s`'den gelir; tekrar gönderme `otp/start`'ı yeniden çağırır.
3. `otp/verify` başarılıysa oturum kayıtlı olur ve karşılama seçimi tamamlanmış sayılır. Ad adımı şu durumlarda
   gelir: `is_new_user` `true` ya da `full_name` boş. Ad girilmeden akış bitmez. Uygulama bu adımda kapanırsa
   (`StoredSession.needsName`, Keychain'de) açılışta ve "Plan"da yine ad istenir.
4. Ad ve soyad ayrı gider (1.5.0): `PATCH /me {given_name, family_name}`, ikisi her zaman birlikte, kırpılmış.
   Her alan en az bir harf içerir, birleşik ad en fazla 80 karakter (`UserAccount.nameLengthRange`). `full_name`'i
   sunucu üretir; istemci `full_name` göndermez. `422` (alan `given_name`) `invalidName` olur.
5. Ayarlar → Profili düzenle aynı kuralı kullanır (`PersonName`). Alanlar `given_name` / `family_name`'den dolar
   (`UserAccount.personName`). Eski hesapta yalnızca `full_name` varsa son kelime soyad, öncesi ad olarak ayrılır; bu
   tahmin yalnızca gösterimdir, sürücü değiştirip kaydedene kadar sunucuya yazılmaz. Kaydedince iki alan da ekranda
   görünen haliyle gider. Profil fotoğrafı (`/me/avatar`) uygulamada henüz yok.

## Rızalar (API-7d)

Belgelerin güncel sürümü ve adresi `AppConfig.legal_documents`'tan gelir (sözleşme 1.5.0, B-24). Tanınmayan tür,
`https` olmayan adres ve 1–32 karakter dışı sürüm atlanır. **Liste boşsa** (sunucuda belge tanımlı değil; bugünkü
durum) rıza ekranları gösterilmez, kayıtta rıza yazılmaz ve onay alınmış sayılmaz: hesap rıza kaydı olmadan açılır,
belgeler tanımlanınca kullanıcı "Şartlar güncellendi" onayını görür. Uygulamada yedek metin ya da adres yoktur. Kayıt
notu yalnızca listede olan belgeleri anar (ikisi, yalnızca şartlar ya da yalnızca aydınlatma). Domain: `ConsentKind`, `Consent`, `LegalDocument`,
`ConsentRepository`; servis: `RemoteConsentRepository`, `ConsentDTO`, `ConsentListDTO`, `RecordConsentRequestDTO`,
`ConsentMapper`; `AppConfigDTO.legalDocuments` (`LegalDocumentDTO`, isteğe bağlı).

1. **Kayıt (ad adımı):** onay kutusu yoktur. "Hesabı oluştur" düğmesinin altında "Hesabı oluşturarak Kullanım
   Şartları'nı kabul etmiş ve Aydınlatma Metni'ni okumuş olursun." notu (belge bağlantılarıyla) durur; düğmeye dokunmak
   kabul sayılır. Önce `PUT /me/consents` `terms` ve `privacy` (`accepted: true`), sonra `PATCH /me`. Pazarlama izni
   kayıtta sorulmaz, yazılmaz; kaydı olmayan `marketing` kapalı sayılır ve yalnızca Ayarlar'dan açılır.
   Rıza yazılamazsa ad kaydedilmez, hata gösterilir.
2. **"Şartlar güncellendi":** kayıtlı kullanıcı ana haritaya geldiğinde (açılış, giriş sonrası) `GET /me/consents`
   okunur. `terms` ya da `privacy` için güncel sürümde `accepted: true` kayıt yoksa (`LegalDocument.pendingAcceptance`)
   tam ekran onay açılır; kapatılamaz, "Kabul ediyorum" ya da "Çıkış yap". Kayıtlar okunamazsa (bağlantı yok)
   gösterilmez, sonraki açılışta yeniden denenir. Mevcut ve hiç kaydı olmayan hesaplar da bu ekranı görür.
3. **Pazarlama izni:** Ayarlar → Gizlilik ve veri → "Kampanya ve duyurular" anahtarı; değişince hemen
   `PUT /me/consents {kind: marketing}`. Yazılamazsa eski değere döner, "Değişiklik kaydedilemedi" gösterilir.
4. Misafir için rıza istenmez (misafir yalnızca haritayı görür, K-30).

| Uç nokta | HTTP | iOS (`ConsentRepositoryError`) |
|---|---|---|
| `/me/consents` | `401` | `notSignedIn` |
| `PUT /me/consents` | `422` | `rejected` |
| `GET /me/consents` | tanınmayan `kind` | atlanır |

## Hata eşlemesi

| Uç nokta | HTTP / `code` | iOS (`PhoneSignInError` / `AccountRepositoryError`) | Ekranda |
|---|---|---|---|
| `otp/start` | `422` | `invalidPhoneNumber` | Telefon alanının altında |
| `otp/start`, `otp/verify` | `429` (+ `Retry-After`) | `rateLimited(retryAfter:)` | "x sn sonra tekrar dene" (başlık yoksa "Biraz sonra") |
| `otp/start` | `503 sms_unavailable` | `smsUnavailable` | Genel uyarı |
| `otp/verify` | `400 invalid_code` | `invalidCode` | Kod alanının altında; alan temizlenir |
| hepsi | bağlantı yok / zaman aşımı | `offline` | Genel uyarı |
| `PATCH /me` | `403 registration_required` | `registrationRequired` | Kayıt/giriş modalı (her istekte, `APIClient.registrationRequired`) |
| `PATCH /me` | `422` | `invalidName` | — (istemci geçersiz adı göndermez) |
| `POST /auth/logout` | `401` | çıkış yerelde tamamlanır | — |

## Sözleşmede olmayan alanlar

- **E-posta:** `User`'da yok. `RemoteAccountRepository.supportsEmail` `false`; Hesap sayfasında e-posta satırı
  gösterilmez. Backend alanı eklediğinde yalnızca depo değişir (`api-inceleme.md` 2.1).
- **Kısa destek kimliği:** yok. `UserAccount.supportID` `nil`; Ayarlar'ın alt bilgisi gösterilmez.

## Çıkış ve hesap silme

İstek başarılıysa: Keychain temizlenir, yeni misafir oturumu açılır, karşılama seçimi sıfırlanır ve uygulama karşılama
ekranına döner. Silme başarısızsa oturum ve seçim kalır, kullanıcıya hata gösterilir.

## Fixture davranışı (yalnızca Debug, `-onsarjBackend fixture`)

`FixtureAuthBackend` bellekte bir backend gibi davranır; yanıtlar sözleşmedeki şemalardır.
- Kod her zaman `123456`; başkası `400 invalid_code`. E.164 olmayan numara `422 validation_failed`.
- `-onsarjAuthScenario newUser` (varsayılan): numara yeni, misafir dönüştürülür, ad adımı gelir.
- `-onsarjAuthScenario existingUser`: numara kayıtlı ve adlı ("Mehmet Yılmaz"), ad adımı gelmez.
- `-onsarjAuthScenario registered`: uygulama kayıtlı ve adlı bir oturumla açılır (`+905321234567`, "Mehmet Yılmaz").
- Oturum bellektedir, Keychain'e yazılmaz; uygulama yeniden açılınca yeni misafirle başlar.
- Karşılama seçimi `onsarj.fixture.onboarding` takımında saklanır. `-onsarjSkipOnboarding YES` seçimi yapılmış sayar;
  `-onsarjResetOnboarding YES` açılışta sıfırlar.
- Rızalar (`GET`/`PUT /me/consents`): yeni kullanıcı ve misafirin kaydı yoktur; `existingUser` ve `registered`
  hesapları `terms` ve `privacy`'yi `2026-11` sürümünde kabul etmiştir. `-onsarjConsentScenario outdated` ile
  `2026-01` sürümünde (açılışta "Şartlar güncellendi"). `PUT` misafirde de kabul edilir; tür ya da 1–32 karakterlik
  sürüm geçersizse `422 validation_failed`. Fixture `app-config`'i (`FixtureAppConfigBackend`) üç belgeyi `2026-11`
  sürümüyle `legal_documents`'ta döner (B-24 önerisi).
