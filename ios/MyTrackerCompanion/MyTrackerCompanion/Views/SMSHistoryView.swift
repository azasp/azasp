import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SMSHistoryView: View {
    @Query(sort: \SMSMessageRecord.receivedAt, order: .reverse) private var records: [SMSMessageRecord]
    @State private var exportDocument: CSVExportDocument?
    @State private var exportName = "mytracker-sms-history.csv"
    @State private var isExporting = false

    var body: some View {
        NavigationStack {
            List {
                if records.isEmpty {
                    ContentUnavailableView(
                        "No imported messages",
                        systemImage: "message.badge",
                        description: Text("Use the MyTracker Shortcuts actions to import historical or new bank messages.")
                    )
                } else {
                    Section {
                        HStack {
                            Text("\(records.count) stored locally")
                            Spacer()
                            Button {
                                prepareExport()
                            } label: {
                                Label("Export CSV", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    ForEach(records) { record in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(record.sender).font(.caption.weight(.semibold))
                                Spacer()
                                Text(record.receivedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Text(record.body)
                                .font(.subheadline)
                                .lineLimit(4)
                            HStack(spacing: 8) {
                                Text(record.eventKind.replacingOccurrences(of: "_", with: " ").capitalized)
                                if let amount = record.amount {
                                    Text(amount, format: .currency(code: "INR"))
                                }
                                Spacer()
                                Label(syncStatusTitle(record.syncState), systemImage: syncStatusSymbol(record.syncState))
                                    .foregroundStyle(record.syncState == "synced" ? .green : .secondary)
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Imported Messages")
            .fileExporter(
                isPresented: $isExporting,
                document: exportDocument,
                contentType: .commaSeparatedText,
                defaultFilename: exportName
            ) { _ in
                exportDocument = nil
            }
        }
    }

    private func prepareExport() {
        let rows = records.map { record in
            [
                record.receivedAt.ISO8601Format(),
                record.sender,
                record.eventKind,
                record.amount.map { String($0) } ?? "",
                record.merchant ?? "",
                record.syncState,
                record.body
            ].map(csvEscape).joined(separator: ",")
        }
        let header = "received_at,sender,event_kind,amount,merchant,sync_state,message_body"
        exportDocument = CSVExportDocument(text: ([header] + rows).joined(separator: "\n"))
        isExporting = true
    }

    private func syncStatusTitle(_ value: String) -> String {
        switch value {
        case "synced": return "Synced"
        case "local_only": return "Local only"
        default: return "Pending"
        }
    }

    private func syncStatusSymbol(_ value: String) -> String {
        switch value {
        case "synced": return "checkmark.icloud"
        case "local_only": return "iphone"
        default: return "clock"
        }
    }

    private func csvEscape(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

struct CSVExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText] }
    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
