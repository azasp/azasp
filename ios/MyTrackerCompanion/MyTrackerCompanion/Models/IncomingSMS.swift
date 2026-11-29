import Foundation
import CryptoKit

struct IncomingSMS: Codable, Identifiable, Hashable {
    var sender: String
    var body: String
    var receivedAt: Date
    var source: String
    var syncState: String

    var id: String { fingerprint }

    var fingerprint: String {
        let normalizedSender = sender.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let input = "\(normalizedSender)|\(receivedAt.timeIntervalSince1970)|\(normalizedBody)"
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    init(sender: String, body: String, receivedAt: Date, source: String = "ios_shortcuts", syncState: String = "pending") {
        self.sender = String(sender.prefix(120))
        self.body = String(body.prefix(4_000))
        self.receivedAt = receivedAt
        self.source = source
        self.syncState = syncState
    }

    var serverPayload: [String: Any] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return [
            "sender": sender,
            "body": body,
            "received_at": formatter.string(from: receivedAt)
        ]
    }
}
