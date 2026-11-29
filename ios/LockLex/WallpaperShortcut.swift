import Foundation
import AppIntents

// Public Shortcuts URL protocol; the named shortcut is installed by the user.
enum WallpaperShortcut {
    static let name = "LockLex"
    static let callbackScheme = "locklex"
    static let callbackHost = "wallpaper"
    enum Outcome: Equatable {
        case success
        case cancelled
        case failed(String?)
    }

    static func runURL(token: String) -> URL {
        func callback(_ action: String) -> String {
            var url = URLComponents()
            url.scheme = callbackScheme
            url.host = callbackHost
            url.path = "/" + action
            url.queryItems = [URLQueryItem(name: "token", value: token)]
            return url.url!.absoluteString
        }
        var url = URLComponents()
        url.scheme = "shortcuts"
        url.host = "x-callback-url"
        url.path = "/run-shortcut"
        let parameters = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "x-success", value: callback("success")),
            URLQueryItem(name: "x-cancel", value: callback("cancel")),
            URLQueryItem(name: "x-error", value: callback("error"))
        ]
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        url.percentEncodedQuery = parameters.map {
            $0.name + "=" + ($0.value ?? "").addingPercentEncoding(withAllowedCharacters: unreserved)!
        }.joined(separator: "&")
        return url.url!
    }

    static func outcome(from url: URL, pendingToken: String) -> Outcome? {
        guard !pendingToken.isEmpty,
              url.scheme == callbackScheme, url.host == callbackHost,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              items.first(where: { $0.name == "token" })?.value == pendingToken else { return nil }
        switch url.path {
        case "/success": return .success
        case "/cancel": return .cancelled
        case "/error": return .failed(items.first(where: { $0.name == "errorMessage" })?.value)
        default: return nil
        }
    }

    // Configure only with a genuine, tested LockLex-specific iCloud share link.
    // Until then, the app offers manual setup instead of a dead import link.
    static func sharedLink(_ value: String?) -> URL? {
        guard let value, let url = URL(string: value),
              url.scheme == "https", url.host == "www.icloud.com",
              url.pathComponents.count == 3, url.pathComponents[1] == "shortcuts",
              !url.pathComponents[2].isEmpty else { return nil }
        return url
    }
    static func automationLink(_ value: String?, majorVersion: Int) -> URL? {
        guard majorVersion >= 27 else { return nil }
        return sharedLink(value)
    }
    static var automationInstallURL: URL? {
        automationLink(Bundle.main.object(forInfoDictionaryKey: "LockLexAutomationInstallURL") as? String,
                       majorVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
    }
    static var installURL: URL? {
        sharedLink(Bundle.main.object(forInfoDictionaryKey: "LockLexShortcutInstallURL") as? String)
    }
}

struct LockLexAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GetDailyWallpaper(),
            phrases: ["Get daily wallpaper from \(.applicationName)", "Generate wallpaper with \(.applicationName)"],
            shortTitle: "Get Daily Wallpaper",
            systemImageName: "photo"
        )
    }
}
