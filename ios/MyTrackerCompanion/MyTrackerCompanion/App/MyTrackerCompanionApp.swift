import SwiftUI
import SwiftData

@main
struct MyTrackerCompanionApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: SMSMessageRecord.self)
    }
}
