import Foundation

enum AppConfiguration {
    static var supabaseURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "MyTrackerSupabaseURL") as? String,
              let url = URL(string: value),
              url.scheme == "https" else {
            return nil
        }
        return url
    }

    static var publishableKey: String? {
        let value = (Bundle.main.object(forInfoDictionaryKey: "MyTrackerSupabasePublishableKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value?.isEmpty == false ? value : nil
    }

    static var appGroupIdentifier: String {
        (Bundle.main.object(forInfoDictionaryKey: "MyTrackerAppGroupIdentifier") as? String)
            ?? "group.com.azasp.mytracker"
    }

    static var isConfigured: Bool {
        supabaseURL != nil && publishableKey != nil
    }
}
