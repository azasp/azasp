import Foundation

struct DeviceRegistrationResponse: Decodable {
    let deviceID: String
    let deviceSecret: String
    let deviceIdentifier: String
    let status: String
    let message: String

    enum CodingKeys: String, CodingKey {
        case deviceID = "device_id"
        case deviceSecret = "device_secret"
        case deviceIdentifier = "device_identifier"
        case status
        case message
    }
}

struct DeviceStatusResponse: Decodable {
    let deviceID: String
    let status: String
    let deviceIdentifier: String
    let lastImportAt: Date?

    enum CodingKeys: String, CodingKey {
        case deviceID = "device_id"
        case status
        case deviceIdentifier = "device_identifier"
        case lastImportAt = "last_import_at"
    }
}

struct SMSImportResponse: Decodable {
    let batchID: String
    let received: Int
    let newMessages: Int
    let importedTransactions: Int
    let skippedMessages: Int
    let repaymentEvents: Int
    let messageBodiesStored: Bool

    enum CodingKeys: String, CodingKey {
        case batchID = "batch_id"
        case received
        case newMessages = "new_messages"
        case importedTransactions = "imported_transactions"
        case skippedMessages = "skipped_messages"
        case repaymentEvents = "repayment_events"
        case messageBodiesStored = "message_bodies_stored"
    }
}

enum SupabaseFunctionsError: LocalizedError {
    case notConfigured
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Add the Supabase URL and publishable key to Config/Secrets.xcconfig, then rebuild."
        case .invalidResponse:
            return "Supabase returned an invalid response."
        case .server(let message):
            return message
        }
    }
}

final class SupabaseFunctionsAPI {
    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared) {
        self.session = session
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func registerDevice(pairingCode: String, deviceName: String) async throws -> DeviceRegistrationResponse {
        let payload: [String: Any] = [
            "action": "register",
            "pairing_code": pairingCode,
            "device_identifier": deviceName
        ]
        let data = try await post("device-enrollment", payload: payload, bearer: nil)
        return try decoder.decode(DeviceRegistrationResponse.self, from: data)
    }

    func getDeviceStatus(secret: String) async throws -> DeviceStatusResponse {
        let data = try await post("device-enrollment", payload: [
            "action": "status",
            "device_secret": secret
        ], bearer: nil)
        return try decoder.decode(DeviceStatusResponse.self, from: data)
    }

    func importMessages(_ messages: [IncomingSMS], credentials: DeviceCredentials) async throws -> SMSImportResponse {
        let data = try await post("sms-import", payload: [
            "device_id": credentials.deviceID,
            "messages": messages.map(\.serverPayload)
        ], bearer: credentials.deviceSecret)
        return try decoder.decode(SMSImportResponse.self, from: data)
    }

    private func post(_ functionName: String, payload: [String: Any], bearer: String?) async throws -> Data {
        guard AppConfiguration.isConfigured,
              let baseURL = AppConfiguration.supabaseURL,
              let publishableKey = AppConfiguration.publishableKey else {
            throw SupabaseFunctionsError.notConfigured
        }

        let endpoint = baseURL
            .appendingPathComponent("functions")
            .appendingPathComponent("v1")
            .appendingPathComponent(functionName)

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(bearer ?? publishableKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseFunctionsError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            let serverMessage = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? String
            throw SupabaseFunctionsError.server(serverMessage ?? "Supabase request failed (HTTP \(http.statusCode)).")
        }
        return data
    }
}
