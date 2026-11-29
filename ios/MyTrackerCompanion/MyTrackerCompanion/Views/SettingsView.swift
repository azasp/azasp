import SwiftUI

struct SettingsView: View {
    @State private var pairingCode = ""
    @State private var deviceStatus = "Not paired"
    @State private var deviceName = "MyTracker iPhone"
    @State private var notice = ""
    @State private var isWorking = false
    @State private var hasPairedDevice = false

    private let api = SupabaseFunctionsAPI()

    var body: some View {
        NavigationStack {
            Form {
                Section("Supabase connection") {
                    LabeledContent("Project", value: AppConfiguration.supabaseURL?.host() ?? "Not configured")
                    LabeledContent("Publishable key", value: AppConfiguration.publishableKey == nil ? "Missing" : "Configured")
                    Text("The publishable key is a client key, not a service-role or secret key. The device credential is stored in iOS Keychain.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Pair this iPhone") {
                    TextField("Pairing code from MyTracker web", text: $pairingCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    TextField("Device name", text: $deviceName)
                    Button {
                        Task { await pairDevice() }
                    } label: {
                        if isWorking { ProgressView() } else { Text("Pair iPhone") }
                    }
                    .disabled(isWorking || pairingCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    LabeledContent("Approval status", value: deviceStatus)
                    Button("Refresh approval status") {
                        Task { await refreshStatus() }
                    }
                    .disabled(isWorking)
                }

                Section("Import privacy") {
                    Label("Original SMS text is kept in the local SwiftData store.", systemImage: "iphone")
                    Label("Supabase receives recognized messages transiently for parsing; database rows retain transaction/event metadata, not the message body.", systemImage: "lock.shield")
                    Label("Only approved paired devices can submit imports.", systemImage: "checkmark.shield")
                    Text("Unclassified messages remain on the iPhone and are not uploaded by the app's sync flow.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !notice.isEmpty {
                    Section("Status") {
                        Text(notice).font(.footnote)
                    }
                }

                if hasPairedDevice {
                    Section {
                        Button("Forget pairing on this iPhone", role: .destructive) {
                            do {
                                try KeychainDeviceStore.remove()
                                hasPairedDevice = false
                                deviceStatus = "Not paired"
                                notice = "Local device credentials removed. Also revoke the device from MyTracker to disable its server credential."
                            } catch {
                                notice = error.localizedDescription
                            }
                        }
                    }
                }
            }
            .navigationTitle("Setup")
            .task { await refreshStatus() }
        }
    }

    @MainActor
    private func pairDevice() async {
        guard AppConfiguration.isConfigured else {
            notice = SupabaseFunctionsError.notConfigured.localizedDescription
            return
        }
        isWorking = true
        defer { isWorking = false }

        do {
            let response = try await api.registerDevice(
                pairingCode: pairingCode.trimmingCharacters(in: .whitespacesAndNewlines),
                deviceName: deviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "MyTracker iPhone" : deviceName
            )
            try KeychainDeviceStore.save(DeviceCredentials(
                deviceID: response.deviceID,
                deviceSecret: response.deviceSecret,
                deviceName: response.deviceIdentifier
            ))
            hasPairedDevice = true
            pairingCode = ""
            deviceStatus = response.status.replacingOccurrences(of: "_", with: " ").capitalized
            notice = response.message
        } catch {
            notice = error.localizedDescription
        }
    }

    @MainActor
    private func refreshStatus() async {
        guard !isWorking else { return }
        do {
            guard let credentials = try KeychainDeviceStore.load() else {
                hasPairedDevice = false
                deviceStatus = "Not paired"
                return
            }
            hasPairedDevice = true
            isWorking = true
            defer { isWorking = false }
            let response = try await api.getDeviceStatus(secret: credentials.deviceSecret)
            deviceStatus = response.status.replacingOccurrences(of: "_", with: " ").capitalized
            if response.status == "approved" {
                notice = "This iPhone is approved and ready to sync."
            } else if response.status == "pending_approval" {
                notice = "An administrator must approve this device in MyTracker before syncing can begin."
            } else {
                notice = "Device status: \(response.status)."
            }
        } catch {
            notice = error.localizedDescription
        }
    }
}
