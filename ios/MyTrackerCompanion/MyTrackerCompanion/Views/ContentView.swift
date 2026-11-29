import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \SMSMessageRecord.receivedAt, order: .reverse) private var records: [SMSMessageRecord]

    @State private var queueNotice = "Ready"
    @State private var syncNotice = ""
    @State private var isWorking = false

    private var pendingRecords: [SMSMessageRecord] {
        records.filter { $0.syncState == "pending" && $0.eventKind != "unclassified" }
    }

    var body: some View {
        TabView {
            dashboard
                .tabItem { Label("Overview", systemImage: "chart.bar.xaxis") }
            SMSHistoryView()
                .tabItem { Label("Messages", systemImage: "message") }
            SettingsView()
                .tabItem { Label("Setup", systemImage: "gearshape") }
        }
        .task {
            processSharedInbox()
            await syncPendingMessages()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                processSharedInbox()
                Task { await syncPendingMessages() }
            }
        }
    }

    private var dashboard: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MyTracker Companion").font(.largeTitle.bold())
                        Text("Your SMS stay on this iPhone. Parsed transaction data syncs to your MyTracker account.")
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        metric(title: "Messages", value: "\(records.count)", icon: "message")
                        metric(title: "Transactions", value: "\(records.filter(\.isTransaction).count)", icon: "indianrupeesign.circle")
                        metric(title: "Waiting to sync", value: "\(pendingRecords.count)", icon: "arrow.triangle.2.circlepath")
                    }

                    GroupBox("Import status") {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(queueNotice, systemImage: "tray.and.arrow.down")
                            if !syncNotice.isEmpty {
                                Text(syncNotice).font(.footnote).foregroundStyle(.secondary)
                            }
                            HStack {
                                Button("Process Shortcut Queue") { processSharedInbox() }
                                    .buttonStyle(.bordered)
                                    .disabled(isWorking)
                                Button("Sync Now") { Task { await syncPendingMessages() } }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(isWorking || pendingRecords.isEmpty)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    GroupBox("How import works") {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Historical bank SMS: run the MyTracker History Import shortcut.", systemImage: "calendar")
                            Label("New bank SMS: a Message automation queues the alert and runs Sync Pending SMS.", systemImage: "bolt")
                            Label("Unclassified messages remain local only.", systemImage: "checklist")
                        }
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let latest = records.first {
                        GroupBox("Most recent imported message") {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(latest.sender).font(.caption).foregroundStyle(.secondary)
                                Text(latest.body).lineLimit(3)
                                Text(latest.receivedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func metric(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).foregroundStyle(.tint)
            Text(value).font(.title2.bold()).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func processSharedInbox() {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }

        do {
            let messages = try SharedMessageInbox.snapshot()
            var inserted = 0
            for message in messages {
                let fingerprint = message.fingerprint
                let descriptor = FetchDescriptor<SMSMessageRecord>(
                    predicate: #Predicate { $0.fingerprint == fingerprint }
                )
                if try modelContext.fetch(descriptor).isEmpty {
                    modelContext.insert(SMSMessageRecord(
                        message: message,
                        parsed: IndiaBankSmsParser.parse(message.body)
                    ))
                    inserted += 1
                }
            }
            try modelContext.save()
            try SharedMessageInbox.remove(Set(messages.map(\.fingerprint)))
            queueNotice = inserted == 0
                ? "No new shortcut messages waiting."
                : "Added \(inserted) new message(s) to local history."
        } catch {
            queueNotice = error.localizedDescription
        }
    }

    @MainActor
    private func syncPendingMessages() async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }

        do {
            guard let credentials = try KeychainDeviceStore.load() else {
                syncNotice = "Pair this iPhone from the Setup tab before syncing."
                return
            }

            let descriptor = FetchDescriptor<SMSMessageRecord>(
                predicate: #Predicate { $0.syncState == "pending" },
                sortBy: [SortDescriptor(\SMSMessageRecord.receivedAt)]
            )
            let pending = try modelContext.fetch(descriptor)
            let classified = pending.filter { $0.eventKind != "unclassified" }
            let localOnly = pending.filter { $0.eventKind == "unclassified" }
            localOnly.forEach { $0.syncState = "local_only" }
            try modelContext.save()

            guard !classified.isEmpty else {
                syncNotice = "No recognized transaction messages are waiting to sync."
                return
            }

            var totalImported = 0
            for start in stride(from: 0, to: classified.count, by: 250) {
                let end = min(start + 250, classified.count)
                let batch = Array(classified[start..<end])
                let payload = batch.map {
                    IncomingSMS(sender: $0.sender, body: $0.body, receivedAt: $0.receivedAt)
                }
                let result = try await SupabaseFunctionsAPI().importMessages(payload, credentials: credentials)
                totalImported += result.importedTransactions
                for record in batch {
                    record.syncState = "synced"
                    record.syncNote = nil
                }
                try modelContext.save()
            }
            syncNotice = "Synced \(classified.count) messages. \(totalImported) new transaction(s) were created in MyTracker."
        } catch {
            syncNotice = error.localizedDescription
        }
    }
}
