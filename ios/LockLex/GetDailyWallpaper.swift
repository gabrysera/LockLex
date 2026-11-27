import AppIntents
import UniformTypeIdentifiers
import UIKit

struct GetDailyWallpaper: AppIntent {
    static var title: LocalizedStringResource = "Get Daily Wallpaper"
    static var description = IntentDescription("Generate today's LockLex wallpaper using the selected deck.")
    static var openAppWhenRun = false

    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let deck = try Deck.selected()
        guard let data = Wallpaper.render(deck).pngData() else {
            throw NSError(domain: "LockLex", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not render wallpaper."])
        }
        return .result(value: IntentFile(data: data, filename: "locklex.png", type: .png))
    }
}
