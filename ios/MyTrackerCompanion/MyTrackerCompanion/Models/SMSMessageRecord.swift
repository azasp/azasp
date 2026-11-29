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


/// Shared persistent store used by the app and its App Intents.
/// This avoids an App Group entitlement, so the app can be re-signed with
/// a free Apple Account for personal sideloading.
@MainActor
enum LocalSMSStore {
    private static var cachedContainer: ModelContainer?

    static func makeContext() throws -> ModelContext {
        let container: ModelContainer
        if let cachedContainer {
            container = cachedContainer
        } else {
            let created = try ModelContainer(for: SMSMessageRecord.self)
            cachedContainer = created
            container = created
        }
        return ModelContext(container)
    }

    static func enqueue(_ message: IncomingSMS) throws {
        let context = try makeContext()
        let fingerprint = message.fingerprint
        let descriptor = FetchDescriptor<SMSMessageRecord>(
            predicate: #Predicate { $0.fingerprint == fingerprint }
        )
        guard try context.fetch(descriptor).isEmpty else { return }

        context.insert(SMSMessageRecord(
            message: message,
            parsed: IndiaBankSmsParser.parse(message.body)
        ))
        try context.save()
    }
}
