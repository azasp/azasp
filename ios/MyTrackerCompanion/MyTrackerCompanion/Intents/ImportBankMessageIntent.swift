import AppIntents
import Foundation

struct ImportBankMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Queue SMS in MyTracker"
    static var description = IntentDescription(
        "Save an SMS or bank alert to the MyTracker on-device queue. Run Sync Pending SMS after a history import or new-message automation."
    )
    static var openAppWhenRun = false

    @Parameter(title: "Message Text", description: "The full text of the SMS or bank alert.")
    var messageText: String

    @Parameter(title: "Sender", description: "The sender ID shown in Messages.")
    var sender: String

    @Parameter(title: "Received At", description: "The original date and time of the message.")
    var receivedAt: Date

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmed = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AppIntentImportError.emptyMessage }

        let message = IncomingSMS(sender: sender, body: trimmed, receivedAt: receivedAt)
        try SharedMessageInbox.append(message)
        let parsed = IndiaBankSmsParser.parse(trimmed)
        let resultText = parsed.eventKind == "unclassified"
            ? "Message saved locally. No transaction was detected, so it will not be uploaded."
            : "Bank alert queued. Run Sync Pending SMS to upload it."
        return .result(dialog: IntentDialog(stringLiteral: resultText))
    }
}

enum AppIntentImportError: LocalizedError {
    case emptyMessage
    var errorDescription: String? { "The message text is empty." }
}

struct MyTrackerAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: ImportBankMessageIntent(),
                phrases: [
                    "Queue this SMS in \(.applicationName)",
                    "Import a bank message into \(.applicationName)"
                ],
                shortTitle: "Queue SMS",
                systemImageName: "tray.and.arrow.down"
            ),
            AppShortcut(
                intent: SyncPendingMessagesIntent(),
                phrases: [
                    "Sync pending messages to \(.applicationName)",
                    "Sync bank SMS with \(.applicationName)"
                ],
                shortTitle: "Sync SMS",
                systemImageName: "arrow.triangle.2.circlepath"
            )
        ]
    }
}
