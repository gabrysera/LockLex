import AppIntents
import UniformTypeIdentifiers
import UIKit

struct GetDailyWallpaper: AppIntent {
    static var title: LocalizedStringResource = "Get Daily Wallpaper"
    static var description = IntentDescription("Generate today's LockLex wallpaper using the last saved language and level. No shortcut reconfiguration is needed when the deck changes.")
    static var openAppWhenRun = false

    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        return .result(value: try Self.wallpaperFile())
    }

    @MainActor static func wallpaperFile(date: Date = Date()) throws -> IntentFile {
        let deck = try Deck.selected()
        guard let data = Wallpaper.render(deck, date: date).pngData() else {
            throw NSError(domain: "LockLex", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not render wallpaper."])
        }
        return IntentFile(data: data, filename: "locklex.png", type: .png)
    }
}
