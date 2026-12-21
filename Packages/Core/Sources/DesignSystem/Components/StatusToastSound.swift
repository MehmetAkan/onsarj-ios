import AudioToolbox
import Foundation

/// Bildirim gelince çalan kısa ses: başarıda "eklendi", hatada "eklenemedi" (tasarımcının sesleri). Uyarıda ses
/// çalmaz; hafif titreşim yeterlidir (`StatusToastHost`).
///
/// Sistem sesi olarak çalınır (`AudioServicesPlaySystemSound`): sessiz anahtarı açıkken ve sistem ses efektleri
/// kapalıyken çalmaz, uygulamanın ses oturumuna dokunmaz; navigasyonun sesli yönlendirmesini kesmez. Ses dosyaları
/// `Resources/Sounds/` altındadır. Uygulamanın kendi (push) bildirim sesi `yanki.wav` ayrıdır ve
/// `App/Resources/Sounds/` altında durur.
@MainActor
enum StatusToastSound {
    private static var loaded: [StatusToast.Kind: SystemSoundID] = [:]

    static func play(_ kind: StatusToast.Kind) {
        guard let id = soundID(for: kind) else { return }
        AudioServicesPlaySystemSound(id)
    }

    /// Ses ilk çalışta yüklenir ve uygulama boyunca saklanır. Dosya bulunamazsa ses çalmaz, titreşim yine olur.
    private static func soundID(for kind: StatusToast.Kind) -> SystemSoundID? {
        if let id = loaded[kind] { return id }
        guard let url = url(for: kind) else { return nil }
        var id: SystemSoundID = 0
        guard AudioServicesCreateSystemSoundID(url as CFURL, &id) == kAudioServicesNoError else { return nil }
        loaded[kind] = id
        return id
    }

    static func url(for kind: StatusToast.Kind) -> URL? {
        guard let name = fileName(for: kind) else { return nil }
        return Bundle.module.url(forResource: name, withExtension: "wav")
            ?? Bundle.module.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
    }

    private static func fileName(for kind: StatusToast.Kind) -> String? {
        switch kind {
        case .success: "eklendi"
        case .error: "eklenemedi"
        case .warning: nil
        }
    }
}
