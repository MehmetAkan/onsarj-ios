# Bildirimler (APNs yükü)

**Durum:** Sözleşme 1.5.0'da tanımlı (`PUT /me/push-device` açıklaması). iOS'ta `PushNotifications` modülü henüz boş;
yük çözümlemesi ve yönlendirme yazılmadı. Bu belge yük biçimini, modül yazılırken kullanılmak üzere kaydeder.

## Yük

```json
{
  "aps": {"alert": {"title": "…", "body": "…"}, "sound": "yanki.wav"},
  "type": "plan_ready",
  "target": {"screen": "plan", "id": "<plan kimliği>"},
  "notification_id": "<bildirim kimliği>"
}
```

- **Anahtarlar** (1.5.0): `type`, `target {screen, id}`, `notification_id`. Eski `tip`, `hedef {ekran, id}` ve `id`
  kalktı; iOS ve Android aynı biçimi kullanır.
- **Türler:** bugün gönderilen tek tür `plan_ready`'dir (`AppConfig.notifications.kinds`) ve yalnızca iOS cihazlarına
  gider. Tanınmayan `type` ya da `target.screen` gelirse uygulama yalnızca açılır, hiçbir ekrana yönlenmez.
- **Ses:** `aps.sound` = `yanki.wav`. Dosya uygulama paketinde: `App/Resources/Sounds/yanki.wav` (16 bit PCM, mono,
  44,1 kHz, 0,84 sn). `App/` senkronize klasör olduğu için derlenen `Onsarj.app`'in kökünde yer alır (2026-12-23'te
  derleme çıktısında doğrulandı). Dosya bulunamazsa iOS sistem sesini çalar.
- **Sessiz bildirime** kritik iş yüklenmez (K-09).

## Açık noktalar

- CLAUDE.md K-09 yük alanlarını eski adlarla (`tip`, `hedef: {ekran, id}`) anlatıyor; karar defterini yalnızca proje
  sahibi güncelleyebilir.
- Gerçek cihaza bildirim gönderimi backend tarafında henüz denenmedi (MOBIL_OZET 1.5.0, "Henüz denenmeyenler").
