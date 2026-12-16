import Foundation
import Observation
import OnsarjDomain

/// SMS kodu ekranının durumu: girilen kod, gönderim, hata ve tekrar gönderme süresi.
@MainActor
@Observable
final class VerificationCodeModel {
    /// Doğrulamayı yapan kapanış.
    typealias SubmitHandler = @MainActor (_ code: String) async throws(PhoneSignInError) -> Void
    /// Kodu yeniden gönderen kapanış; yeni bekleme süresini (saniye) döner.
    typealias ResendHandler = @MainActor () async throws(PhoneSignInError) -> Int

    /// SMS kodunun hane sayısı.
    static let codeLength = 6

    /// Kodun gönderildiği numara, ekrandaki biçimiyle: `"+90 553 735 93 94"`.
    let phoneNumber: String

    /// Girilen kod; yalnızca rakam, en fazla `codeLength` hane.
    private(set) var code: String

    /// Son gönderimin ya da yeniden göndermenin hatası; alan kırmızı çerçeveyle gösterilir. Yeni bir rakam
    /// yazıldığında temizlenir.
    private(set) var error: PhoneSignInError?

    /// Ekranın üstündeki kırmızı bildirim; her başarısızlıkta yenidir, yeni bir rakam yazıldığında veya bildirim
    /// kapanınca `nil`.
    private(set) var failure: SignInFailure?

    /// Süren gönderim. Varken ikinci bir gönderim başlatılmaz.
    private(set) var submission: Task<Void, Never>?

    /// Geri sayımın son başladığı an.
    private(set) var resendCountdownStart: Date

    /// Tekrar gönderme için beklenecek süre, saniye; her gönderimde sunucunun `resend_after_s` değeri.
    private(set) var resendInterval: TimeInterval

    /// Süren yeniden gönderme.
    private(set) var resending: Task<Void, Never>?

    @ObservationIgnored private let onSubmit: SubmitHandler
    @ObservationIgnored private let onResend: ResendHandler

    /// - Parameters:
    ///   - phoneNumber: Kodun gönderildiği numara, ekrandaki biçimiyle.
    ///   - resendInterval: Tekrar gönderme için beklenecek süre, saniye.
    ///   - startedAt: Geri sayımın başladığı an; ekranın açıldığı an.
    ///   - code: Başlangıç kodu.
    ///   - error: Başlangıç hatası.
    ///   - onSubmit: Doğrulamayı yapan kapanış.
    ///   - onResend: Kodu yeniden gönderen kapanış.
    init(
        phoneNumber: String,
        resendInterval: TimeInterval,
        startedAt: Date = .now,
        code: String = "",
        error: PhoneSignInError? = nil,
        onSubmit: @escaping SubmitHandler,
        onResend: @escaping ResendHandler
    ) {
        self.phoneNumber = phoneNumber
        self.resendInterval = resendInterval
        self.resendCountdownStart = startedAt
        self.code = Self.sanitized(code)
        self.error = error
        failure = error.map { SignInFailure(error: $0) }
        self.onSubmit = onSubmit
        self.onResend = onResend
    }

    var isComplete: Bool {
        code.count == Self.codeLength
    }

    var isSubmitting: Bool {
        submission != nil
    }

    /// "Devam" butonu: kod tamken ve gönderim sürmüyorken etkin.
    var canSubmit: Bool {
        isComplete && !isSubmitting
    }

    // MARK: - Kod girişi

    /// Alandaki metni süzer ve kodu günceller.
    ///
    /// Rakam dışı karakterler atılır, fazla haneler kesilir. Yeni bir rakam eklendiyse
    /// önceki hata temizlenir. Kod tamamlandığında kendiliğinden gönderilir.
    func updateCode(_ input: String) {
        let digits = Self.sanitized(input)
        guard digits != code else { return }
        if digits.count > code.count {
            error = nil
            failure = nil
        }
        code = digits
        if isComplete {
            submit()
        }
    }

    /// Kodu gönderir. Kod eksikse ya da bir gönderim sürüyorsa hiçbir şey yapmaz;
    /// otomatik gönderim ile butonun aynı anda tetiklenmesi böyle engellenir.
    func submit() {
        guard canSubmit else { return }
        let code = code
        submission = Task {
            await perform(code)
        }
    }

    /// Kod reddedildiyse alan temizlenir; kullanıcı kodu baştan yazar.
    private func perform(_ code: String) async {
        defer { submission = nil }
        do {
            try await onSubmit(code)
        } catch {
            fail(error)
            if error == .invalidCode {
                self.code = ""
            }
            restartCountdownIfRateLimited(error, at: .now)
        }
    }

    private func fail(_ error: PhoneSignInError) {
        self.error = error
        failure = SignInFailure(error: error)
    }

    func dismissFailure() {
        failure = nil
    }

    private static func sanitized(_ input: String) -> String {
        String(input.filter { $0.isASCII && $0.isNumber }.prefix(codeLength))
    }

    // MARK: - Tekrar gönderme

    /// Tekrar göndermenin mümkün olacağı an.
    ///
    /// Geri sayım sayaç azaltarak değil bu andan hesaplanır; uygulama arka plandayken
    /// geçen süre de böylece sayılır.
    var resendAvailableAt: Date {
        resendCountdownStart.addingTimeInterval(resendInterval)
    }

    /// Verilen anda tekrar göndermeye kalan tam saniye, yukarı yuvarlanmış. Süre dolduysa 0.
    func remainingResendSeconds(at date: Date) -> Int {
        let remaining = resendAvailableAt.timeIntervalSince(date)
        return remaining > 0 ? Int(remaining.rounded(.up)) : 0
    }

    /// Süre dolduysa kodu yeniden ister ve `true` döner; dolmadıysa ya da istek sürüyorsa `false`. Başarılıysa geri
    /// sayım sunucunun yeni süresiyle `date`'ten başlar, alan ve hata temizlenir; başarısızsa hata gösterilir ve
    /// yeniden denenebilir.
    @discardableResult
    func resend(at date: Date = .now) -> Bool {
        guard remainingResendSeconds(at: date) == 0, resending == nil else { return false }
        resending = Task {
            defer { resending = nil }
            do throws(PhoneSignInError) {
                let interval = try await onResend()
                resendInterval = TimeInterval(interval)
                resendCountdownStart = date
                code = ""
                error = nil
            } catch {
                fail(error)
                restartCountdownIfRateLimited(error, at: date)
            }
        }
        return true
    }

    /// `429` sunucunun beklenecek süresini (`Retry-After`) bildirdiyse geri sayım o süreyle `date`'ten yeniden başlar;
    /// bitene kadar "Kodu tekrar gönder" pasiftir. Süre bildirilmediyse geri sayım değişmez.
    private func restartCountdownIfRateLimited(_ error: PhoneSignInError, at date: Date) {
        guard case .rateLimited(let retryAfter?) = error, retryAfter > 0 else { return }
        resendInterval = TimeInterval(retryAfter)
        resendCountdownStart = date
    }
}
