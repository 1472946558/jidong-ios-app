import Foundation

enum AppConfig {
    private static let fallbackAPIBaseURL = AppEnv.apiBaseURL

    static var apiBaseURL: URL? {
        if let value = Bundle.main.object(forInfoDictionaryKey: "TREEHOLE_API_BASE_URL") as? String,
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }
        return fallbackAPIBaseURL
    }

    static var prefersMockData: Bool {
        if let value = Bundle.main.object(forInfoDictionaryKey: "TREEHOLE_USE_MOCK_DATA") as? NSNumber {
            return value.boolValue
        }

        if let value = ProcessInfo.processInfo.environment["TREEHOLE_USE_MOCK_DATA"] {
            return ["1", "true", "yes", "y"].contains(value.lowercased())
        }

        return false
    }

    static func resolvedMediaURL(from rawValue: String?) -> URL? {
        guard let rawValue,
              !rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        if let absolute = URL(string: rawValue), absolute.scheme != nil {
            return absolute
        }

        guard let base = mediaBaseURL else {
            return URL(string: rawValue)
        }
        return URL(string: rawValue, relativeTo: base)?.absoluteURL
    }

    private static var mediaBaseURL: URL? {
        guard let apiBaseURL else { return AppEnv.webBaseURL }

        let raw = apiBaseURL.absoluteString
        if let range = raw.range(of: "/api/v1/") {
            return URL(string: String(raw[..<range.lowerBound]) + "/")
        }
        if let range = raw.range(of: "/api/v1") {
            return URL(string: String(raw[..<range.lowerBound]) + "/")
        }
        return apiBaseURL.deletingLastPathComponent()
    }
}
