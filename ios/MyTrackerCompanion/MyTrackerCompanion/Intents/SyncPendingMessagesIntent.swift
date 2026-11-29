import AppIntents
import Foundation
import SwiftData

struct SyncPendingMessagesIntent: AppIntent {
    static var title: LocalizedStringResource = "Sync Pending SMS to MyTracker"
    static var description = IntentDescription(
        "Upload recognized bank transaction alerts saved on this iPhone using the paired and approved MyTracker device."
    )
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            guard let credentials = try KeychainDeviceStore.load() else {
                return .result(dialog: "Pair this iPhone in MyTracker before syncing.")
            }

            let api = SupabaseFunctionsAPI()
            let status = try await api.getDeviceStatus(secret: credentials.deviceSecret)
            guard status.status == "approved" else {
                let readable = status.status.replacingOccurrences(of: "_", with: " ")
                return .result(dialog: "This iPhone is \(readable). An administrator must approve it before SMS can sync.")
            }

            let context = try LocalSMSStore.makeContext()
            let descriptor = FetchDescriptor<SMSMessageRecord>(
                predicate: #Predicate { $0.syncState == "pending" },
                sortBy: [SortDescriptor(\\SMSMessageRecord.receivedAt)]
            )
            let pending = try context.fetch(descriptor)
            guard !pending.isEmpty else {
                return .result(dialog: "There are no pending SMS messages.")
            }

            let classified = pending.filter { $0.eventKind != "unclassified" }
            let localOnly = pending.filter { $0.eventKind == "unclassified" }
            localOnly.forEach { $0.syncState = "local_only" }
            try context.save()

            guard !classified.isEmpty else {
                return .result(dialog: "No recognized bank transactions were found. Messages remain stored locally.")
            }

            var imported = 0
            var uploaded = 0
            for start in stride(from: 0, to: classified.count, by: 250) {
                let end = min(start + 250, classified.count)
                let batch = Array(classified[start..<end])
                let messages = batch.map {
                    IncomingSMS(sender: $0.sender, body: $0.body, receivedAt: $0.receivedAt)
                }
                let response = try await api.importMessages(messages, credentials: credentials)
                imported += response.importedTransactions
                uploaded += response.received
                for record in batch {
                    record.syncState = "synced"
                }
                try context.save()
            }

            return .result(dialog: "Synced \(uploaded) bank message(s). \(imported) new transaction(s) were added to MyTracker.")
        } catch {
            return .result(dialog: "Messages remain saved locally. Sync could not complete: \(error.localizedDescription)")
        }
    }
}
