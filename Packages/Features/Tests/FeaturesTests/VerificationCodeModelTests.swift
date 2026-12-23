import Foundation
import OnsarjDomain
import Testing

@testable import AuthFeature

@MainActor
@Suite("VerificationCodeModel")
struct VerificationCodeModelTests {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    /// Gönderilen kodları kaydeder; istenirse hata fırlatır ya da serbest bırakılana kadar bekler.
    @MainActor
    private final class SubmitRecorder {
        var codes: [String] = []
        var error: PhoneSignInError?
        var resendResult: Result<Int, PhoneSignInError> = .success(45)
        var resendCount = 0
        private var gate: CheckedContinuation<Void, Never>?
        var holdsSubmission = false

        func resend() async throws(PhoneSignInError) -> Int {
            resendCount += 1
            return try resendResult.get()
        }

        func submit(_ code: String) async throws(PhoneSignInError) {
            codes.append(code)
            if holdsSubmission {
                await withCheckedContinuation { gate = $0 }
            }
            if let error {
                throw error
            }
        }

        func release() {
            gate?.resume()
            gate = nil
        }
    }

    private func makeModel(
        code: String = "",
        error: PhoneSignInError? = nil,
        recorder: SubmitRecorder = SubmitRecorder()
    ) -> VerificationCodeModel {
        VerificationCodeModel(
            phoneNumber: "+90 553 735 93 94",
            resendInterval: 60,
            startedAt: start,
            code: code,
            error: error,
            onSubmit: recorder.submit,
            onResend: recorder.resend
        )
    }

    // MARK: - Geri sayım

    @Test("Kalan süre bitiş zamanından hesaplanır, arada geçen süre de sayılır")
    func countdownIsComputedFromDeadline() {
        let model = makeModel()

        #expect(model.remainingResendSeconds(at: start) == 60)
        #expect(model.remainingResendSeconds(at: start.addingTimeInterval(0.4)) == 60)
        #expect(model.remainingResendSeconds(at: start.addingTimeInterval(1)) == 59)
        // Uygulama 45 saniye arka planda kaldı.
        #expect(model.remainingResendSeconds(at: start.addingTimeInterval(45)) == 15)
        #expect(model.remainingResendSeconds(at: start.addingTimeInterval(60)) == 0)
        #expect(model.remainingResendSeconds(at: start.addingTimeInterval(600)) == 0)
    }

    @Test("Süre dolmadan tekrar gönderilmez; dolunca yeni kod istenir ve sunucunun süresiyle geri sayım başlar")
    func resendRestartsCountdownOnlyAfterDeadline() async {
        let recorder = SubmitRecorder()
        let model = makeModel(code: "12", recorder: recorder)

        #expect(model.resend(at: start.addingTimeInterval(59)) == false)
        #expect(model.resendCountdownStart == start)
        #expect(recorder.resendCount == 0)

        let later = start.addingTimeInterval(75)
        #expect(model.resend(at: later) == true)
        await model.resending?.value
        #expect(recorder.resendCount == 1)
        #expect(model.resendCountdownStart == later)
        #expect(model.remainingResendSeconds(at: later) == 45)
        #expect(model.code.isEmpty)
    }

    @Test("Tekrar gönderme başarısızsa hata gösterilir, geri sayım başlamaz ve yeniden denenebilir")
    func resendFailureIsShown() async {
        let recorder = SubmitRecorder()
        recorder.resendResult = .failure(.smsUnavailable)
        let model = makeModel(recorder: recorder)
        let later = start.addingTimeInterval(75)

        model.resend(at: later)
        await model.resending?.value
        #expect(model.error == .smsUnavailable)
        #expect(model.resendCountdownStart == start)
        #expect(model.resend(at: later))
    }

    @Test("429 tekrar göndermede Retry-After kadar geri sayım başlar; bitene kadar tekrar gönderilmez")
    func rateLimitedResendRestartsCountdown() async {
        let recorder = SubmitRecorder()
        recorder.resendResult = .failure(.rateLimited(retryAfter: 30))
        let model = makeModel(recorder: recorder)
        let later = start.addingTimeInterval(75)

        model.resend(at: later)
        await model.resending?.value
        #expect(model.error == .rateLimited(retryAfter: 30))
        #expect(model.remainingResendSeconds(at: later) == 30)
        #expect(model.resend(at: later.addingTimeInterval(29)) == false)
        #expect(recorder.resendCount == 1)
        #expect(model.resend(at: later.addingTimeInterval(30)))
    }

    @Test("Retry-After bildirilmeyen 429 geri sayımı değiştirmez")
    func rateLimitedWithoutRetryAfterKeepsCountdown() async {
        let recorder = SubmitRecorder()
        recorder.resendResult = .failure(.rateLimited(retryAfter: nil))
        let model = makeModel(recorder: recorder)
        let later = start.addingTimeInterval(75)

        model.resend(at: later)
        await model.resending?.value
        #expect(model.resendCountdownStart == start)
        #expect(model.remainingResendSeconds(at: later) == 0)
    }

    @Test("Doğrulamada 429 alınırsa da Retry-After kadar geri sayım başlar")
    func rateLimitedSubmitRestartsCountdown() async {
        let recorder = SubmitRecorder()
        recorder.error = .rateLimited(retryAfter: 120)
        let model = makeModel(recorder: recorder)

        model.updateCode("123456")
        await model.submission?.value
        #expect(model.remainingResendSeconds(at: .now) > 60)
    }

    // MARK: - Kod girişi

    @Test("Rakam dışı karakterler atılır, en fazla 6 hane kalır")
    func inputIsSanitized() {
        let model = makeModel()

        model.updateCode("1a2-3 ")
        #expect(model.code == "123")

        model.updateCode("١٢٣")
        #expect(model.code.isEmpty)
    }

    @Test("Fazla haneler kesilir")
    func extraDigitsAreDropped() async {
        let recorder = SubmitRecorder()
        let model = makeModel(recorder: recorder)

        model.updateCode("12345678")
        await model.submission?.value

        #expect(model.code == "123456")
        #expect(recorder.codes == ["123456"])
    }

    @Test("6 hane dolduğunda kod kendiliğinden gönderilir")
    func completeCodeIsSubmittedAutomatically() async {
        let recorder = SubmitRecorder()
        let model = makeModel(recorder: recorder)

        model.updateCode("12345")
        #expect(model.submission == nil)

        model.updateCode("123456")
        await model.submission?.value

        #expect(recorder.codes == ["123456"])
        #expect(model.isSubmitting == false)
    }

    @Test("Gönderim sürerken ikinci gönderim yapılmaz")
    func duplicateSubmissionIsPrevented() async {
        let recorder = SubmitRecorder()
        recorder.holdsSubmission = true
        let model = makeModel(recorder: recorder)

        model.updateCode("123456")
        #expect(model.canSubmit == false)
        model.submit()
        // İlk gönderim kapanışa ulaşıp beklemeye geçene kadar ilerlet.
        while recorder.codes.isEmpty {
            await Task.yield()
        }
        model.submit()

        let submission = model.submission
        recorder.release()
        await submission?.value

        #expect(recorder.codes == ["123456"])
        #expect(model.canSubmit == true)
    }

    @Test("Eksik kod gönderilmez")
    func incompleteCodeIsNotSubmitted() {
        let model = makeModel(code: "123")

        model.submit()

        #expect(model.submission == nil)
    }

    // MARK: - Hata

    @Test("Kod reddedilirse hata gösterilir ve alan temizlenir")
    func invalidCodeClearsField() async {
        let recorder = SubmitRecorder()
        recorder.error = .invalidCode
        let model = makeModel(recorder: recorder)

        model.updateCode("123456")
        await model.submission?.value

        #expect(model.error == .invalidCode)
        #expect(model.code.isEmpty)
    }

    @Test("Diğer hatalarda kod kalır; buton tekrar denemek için etkin kalır")
    func otherErrorsKeepCode() async {
        let recorder = SubmitRecorder()
        recorder.error = .offline
        let model = makeModel(recorder: recorder)

        model.updateCode("123456")
        await model.submission?.value

        #expect(model.error == .offline)
        #expect(model.code == "123456")
        #expect(model.canSubmit == true)
    }

    @Test("Yeni bir rakam yazıldığında hata temizlenir, silmek temizlemez")
    func newDigitClearsError() {
        let model = makeModel(code: "123456", error: .invalidCode)

        model.updateCode("12345")
        #expect(model.error == .invalidCode)

        model.updateCode("1234")
        #expect(model.error == .invalidCode)

        model.updateCode("12347")
        #expect(model.error == nil)
    }

    @Test("Her başarısızlık yeni bir bildirim açar; yeni rakam yazılınca bildirim kalkar")
    func failureToastPerAttempt() async {
        let recorder = SubmitRecorder()
        recorder.error = .invalidCode
        let model = makeModel(recorder: recorder)

        model.updateCode("123456")
        await model.submission?.value
        let first = model.failure
        #expect(first?.error == .invalidCode)

        model.updateCode("654321")
        #expect(model.failure == nil)
        await model.submission?.value
        #expect(model.failure != nil)
        #expect(model.failure?.id != first?.id)

        model.dismissFailure()
        #expect(model.failure == nil)
        #expect(model.error == .invalidCode, "Alanın kırmızı çerçevesi bildirimden bağımsızdır")
    }
}
