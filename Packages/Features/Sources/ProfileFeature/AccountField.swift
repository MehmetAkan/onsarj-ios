import DesignSystem
import Foundation
import OnsarjDomain
import SwiftUI

/// Hesap sayfasında değer modalıyla düzenlenen alanlar.
enum AccountField: String, Identifiable {
    case name
    case email

    var id: Self { self }

    var titleKey: LocalizedStringKey {
        switch self {
        case .name: "account.name"
        case .email: "account.email"
        }
    }

    var content: ValueField.Content {
        switch self {
        case .name: .personName
        case .email: .emailAddress
        }
    }

    /// Hesaptaki mevcut değer; e-posta yoksa boş.
    func value(in account: UserAccount) -> String {
        switch self {
        case .name: account.fullName ?? ""
        case .email: account.email ?? ""
        }
    }
}

/// Bir hesap alanının düzenlenen hali: doğrulama ve "Kaydet"in açık olup olmadığı. Kurallar Domain'dedir
/// (`UserAccount`); backend de aynılarını uygular.
struct AccountFieldEditor: Equatable {
    let field: AccountField
    let initialValue: String
    var text: String

    init(field: AccountField, initialValue: String) {
        self.field = field
        self.initialValue = initialValue
        text = initialValue
    }

    /// Kırpılmış metin; kaydedilen değer budur.
    var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Ad `UserAccount.nameLengthRange` (1…80) karakter olmalı. E-posta boş bırakılabilir (kaldırılır); doluysa
    /// geçerli olmalı.
    var isValid: Bool {
        switch field {
        case .name: UserAccount.isValidName(trimmed)
        case .email: trimmed.isEmpty || UserAccount.isValidEmail(trimmed)
        }
    }

    /// Alan doluyken geçersiz: hata satırı gösterilir. Boş ad için hata gösterilmez, yalnızca "Kaydet" kapanır.
    var showsError: Bool {
        !trimmed.isEmpty && !isValid
    }

    var canSave: Bool {
        isValid && trimmed != initialValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
