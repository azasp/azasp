import AppIntents
import Foundation

struct SyncPendingMessagesIntent: AppIntent {
    static var title: LocalizedStringResource = "Sync Pending SMS to MyTracker"
    static var description = IntentDescription(
        "Upload recognized bank transaction alerts from the shared queue using the paired and approved MyTracker device."
    )
    static var openAppWhenRun = false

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

            let queued = try SharedMessageInbox.pending()
            guard !queued.isEmpty else {
                return .result(dialog: "There are no pending SMS messages.")
            }

            let classified = queued.filter {
                IndiaBankSmsParser.parse($0.body).eventKind != "unclassified"
            }
            let localOnly = queued.filter {
                IndiaBankSmsParser.parse($0.body).eventKind == "unclassified"
            }
            try SharedMessageInbox.markLocalOnly(Set(localOnly.map(\.fingerprint)))

            guard !classified.isEmpty else {
                return .result(dialog: "No recognized bank transactions were found. Messages remain stored locally.")
            }

            var imported = 0
            var uploaded = 0
            for start in stride(from: 0, to: classified.count, by: 250) {
                let end = min(start + 250, classified.count)
                let batch = Array(classified[start..<end])
                let response = try await api.importMessages(batch, credentials: credentials)
                imported += response.importedTransactions
                uploaded += response.received
                try SharedMessageInbox.markSynced(Set(batch.map(\.fingerprint)))
            }

            return .result(dialog: "Synced \(uploaded) bank message(s). \(imported) new transaction(s) were added to MyTracker.")
        } catch {
            // Keep queued data intact when the network or server is unavailable.
            return .result(dialog: "Messages remain saved locally. Sync could not complete: \(error.localizedDescription)")
        }
    }
}
