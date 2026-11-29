import Foundation

enum SharedMessageInboxError: LocalizedError {
    case appGroupUnavailable
    case coordinationFailed(String)

    var errorDescription: String? {
        switch self {
        case .appGroupUnavailable:
            return "The MyTracker App Group is not available. Check the App Group capability and provisioning profile."
        case .coordinationFailed(let message):
            return "Could not access the shared import queue: \(message)"
        }
    }
}

/// A tiny App Group inbox. App Intents append messages here; the main app imports
/// them into SwiftData and then clears the queue. The original message body stays
/// on the device and is not written to Supabase tables.
enum SharedMessageInbox {
    private static let fileName = "pending-sms-imports.json"
    private static let lock = NSLock()

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppConfiguration.appGroupIdentifier)?
            .appendingPathComponent(fileName, isDirectory: false)
    }

    static func append(_ message: IncomingSMS) throws {
        try mutate { current in
            var next = current
            if !next.contains(where: { $0.fingerprint == message.fingerprint }) {
                next.append(message)
            }
            return next
        }
    }

    static func drain() throws -> [IncomingSMS] {
        var drained: [IncomingSMS] = []
        try mutate { current in
            drained = current
            return []
        }
        return drained
    }

    private static func mutate(_ transform: ([IncomingSMS]) -> [IncomingSMS]) throws {
        guard let url = fileURL else { throw SharedMessageInboxError.appGroupUnavailable }
        lock.lock()
        defer { lock.unlock() }

        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var operationError: Error?

        coordinator.coordinate(writingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do {
                let existing = (try? Data(contentsOf: coordinatedURL))
                    .flatMap { try? JSONDecoder().decode([IncomingSMS].self, from: $0) } ?? []
                let updated = transform(existing)
                let data = try JSONEncoder().encode(updated)
                try data.write(to: coordinatedURL, options: .atomic)
            } catch {
                operationError = error
            }
        }

        if let coordinationError {
            throw SharedMessageInboxError.coordinationFailed(coordinationError.localizedDescription)
        }
        if let operationError { throw operationError }
    }
}
