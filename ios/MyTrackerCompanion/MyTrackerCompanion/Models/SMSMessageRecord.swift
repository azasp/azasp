import Foundation
import SwiftData

@Model
final class SMSMessageRecord {
    @Attribute(.unique) var fingerprint: String
    var sender: String
    var body: String
    var receivedAt: Date
    var importedAt: Date
    var eventKind: String
    var amount: Double?
    var merchant: String?
    var isTransaction: Bool
    var syncState: String
    var syncNote: String?

    init(message: IncomingSMS, parsed: ParsedBankMessage) {
        fingerprint = message.fingerprint
        sender = message.sender
        body = message.body
        receivedAt = message.receivedAt
        importedAt = .now
        eventKind = parsed.eventKind
        amount = parsed.amount
        merchant = parsed.merchant
        isTransaction = parsed.isTransaction
        syncState = message.syncState
        syncNote = nil
    }
}
