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

/// App Intents append SMS records here, and can upload approved transactions
/// without opening the app. The main app later drains the same queue into SwiftData.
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

    static func pending() throws -> [IncomingSMS] {
        var result: [IncomingSMS] = []
        try mutate { current in
            result = current.filter { $0.syncState == "pending" }
            return current
        }
        return result
    }

    static func markSynced(_ fingerprints: Set<String>) throws {
        guard !fingerprints.isEmpty else { return }
        try mutate { current in
            current.map { message in
                var updated = message
                if fingerprints.contains(message.fingerprint) { updated.syncState = "synced" }
                return updated
            }
        }
    }

    static func markLocalOnly(_ fingerprints: Set<String>) throws {
        guard !fingerprints.isEmpty else { return }
        try mutate { current in
            current.map { message in
                var updated = message
                if fingerprints.contains(message.fingerprint) { updated.syncState = "local_only" }
                return updated
            }
        }
    }

    static func snapshot() throws -> [IncomingSMS] {
        var snapshot: [IncomingSMS] = []
        try mutate { current in
            snapshot = current
            return current
        }
        return snapshot
    }

    static func remove(_ fingerprints: Set<String>) throws {
        guard !fingerprints.isEmpty else { return }
        try mutate { current in
            current.filter { !fingerprints.contains($0.fingerprint) }
        }
    }

    private static func mutate(_ transform: ([IncomingSMS]) -> [IncomingSMS]) throws {
        guard let url = fileURL else { throw SharedMessageInboxError.appGroupUnavailable }
        lock.lock()
        defer { lock.unlock() }

        // NSFileCoordinator needs a target URL. Create an empty JSON queue on first use.
        if !FileManager.default.fileExists(atPath: url.path) {
            try Data("[]".utf8).write(to: url, options: .atomic)
        }

        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var operationError: Error?

        coordinator.coordinate(writingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do {
                let existing = (try? Data(contentsOf: coordinatedURL))
                    .flatMap { try? JSONDecoder().decode([IncomingSMS].self, from: $0) } ?? []
                let updated = transform(existing)
                try JSONEncoder().encode(updated).write(to: coordinatedURL, options: .atomic)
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
