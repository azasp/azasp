import Foundation

struct ParsedBankMessage {
    let eventKind: String
    let amount: Double?
    let merchant: String?
    var isTransaction: Bool {
        eventKind == "expense_debit" || eventKind == "income_credit"
    }
}

enum IndiaBankSmsParser {
    static func parse(_ body: String) -> ParsedBankMessage {
        let amountPattern = #"(?:INR|RS\.?|₹)\s*([0-9][0-9,]*(?:\.\d{1,2})?)"#
        let fallbackAmountPattern = #"([0-9][0-9,]*\.\d{2})\s*(?:INR|RS\.?)"#
        let amount = capture(amountPattern, in: body)
            ?? capture(fallbackAmountPattern, in: body)
        let parsedAmount = amount.flatMap { Double($0.replacingOccurrences(of: ",", with: "")) }

        let cardContext = matches(#"credit\s*card|card\s*(?:account|payment|bill)"#, body)
        let processor = matches(#"billdesk|payment\s+(?:has\s+been\s+)?successfully\s+processed|expected\s+to\s+be\s+credited\s+to\s+your\s+credit\s+card"#, body)
        let cardCredited = matches(#"credited\s+to\s+your\s+credit\s+card|credit\s+card.{0,35}(?:credited|payment\s+received)"#, body)

        var eventKind = "unclassified"
        if cardContext && cardCredited {
            eventKind = "card_payment_credited"
        } else if matches(#"billdesk"#, body) && matches(#"\b(?:debited|paid|sent|upi)\b"#, body) {
            eventKind = "card_payment_bank_debit"
        } else if cardContext && processor {
            eventKind = "card_payment_processed"
        } else if parsedAmount != nil && matches(#"\b(?:debited|spent|purchase|paid|sent|withdrawn)\b"#, body) {
            eventKind = "expense_debit"
        } else if parsedAmount != nil && matches(#"\b(?:credited|received|deposited|refund)\b"#, body) {
            eventKind = "income_credit"
        }

        let merchant = capture(#"\b(?:at|to)\s+([A-Z0-9][A-Z0-9 .&'-]{1,35})"#, in: body)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return ParsedBankMessage(
            eventKind: eventKind,
            amount: (parsedAmount ?? 0) > 0 ? parsedAmount : nil,
            merchant: merchant?.isEmpty == false ? merchant : nil
        )
    }

    private static func matches(_ pattern: String, _ value: String) -> Bool {
        value.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func capture(_ pattern: String, in value: String) -> String? {
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = expression.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: value) else {
            return nil
        }
        return String(value[range])
    }
}
