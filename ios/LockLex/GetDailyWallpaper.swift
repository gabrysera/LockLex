import AppIntents
import UniformTypeIdentifiers
import UIKit

struct GetDailyWallpaper: AppIntent {
    static var title: LocalizedStringResource = "Get Daily Wallpaper"
    static var description = IntentDescription("Generate two random cards from the saved language and level each time this shortcut runs.")
    static var openAppWhenRun = false

    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        return .result(value: try Self.wallpaperFile())
    }

    @MainActor static func wallpaperFile(date: Date = Date(), defaults: UserDefaults = .standard) throws -> IntentFile {
        let deck = try Deck.selected(defaults: defaults)
        let pair = deck.randomCards(excluding: deck.lastPair(defaults: defaults))
        guard let data = Wallpaper.render(deck, date: date, cards: pair).pngData() else {
            throw NSError(domain: "LockLex", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not render wallpaper."])
        }
        deck.remember(pair, defaults: defaults)
        return IntentFile(data: data, filename: "locklex.png", type: .png)
    }
}
