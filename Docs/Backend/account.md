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
| `PATCH` | `/me` | kayıtlı | `{full_name}` | `200 User` | Ad adımı ve Hesap → Ad soyad |
| `POST` | `/auth/logout` | kayıtlı | — | `204` | Hesap → Çıkış yap |
| `DELETE` | `/me` | kayıtlı | — | `204` | Hesap → Hesabı sil |

`locale` alanı `PATCH /me` ile gönderilmez; dil `Accept-Language` başlığıyla gider.

## Akış (K-30)

1. Telefon ekranı numarayı libphonenumber kurallarıyla (`PhoneNumbers`, K-21) geçerli sayınca "Devam" açılır;
   `otp/start` çağrılır. `challenge_id`, `expires_in_s` ve `resend_after_s` yalnızca bellekte tutulur.
2. Kod ekranının tekrar gönderme sayacı `resend_after_s`'den gelir; tekrar gönderme `otp/start`'ı yeniden çağırır.
3. `otp/verify` başarılıysa oturum kayıtlı olur ve karşılama seçimi tamamlanmış sayılır. Ad adımı şu durumlarda
   gelir: `is_new_user` `true` ya da `full_name` boş. Ad girilmeden akış bitmez. Uygulama bu adımda kapanırsa
   (`StoredSession.needsName`, Keychain'de) açılışta ve "Plan"da yine ad istenir.
4. Ad iki alandan birleştirilir: "Ad Soyad", tek boşluk, kırpılmış. Her alan en az bir harf içerir, toplam en fazla
   80 karakter (`UserAccount.nameLengthRange` = sözleşmedeki 1–80).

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
