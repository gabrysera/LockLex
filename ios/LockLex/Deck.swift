import Foundation

struct Card: Codable, Identifiable, Equatable {
    let id: String
    let front: String
    let back: String
    let reading: String?
}

struct Deck: Codable, Identifiable {
    let schemaVersion: Int
    let id: String
    let language: String
    let languageCode: String
    let translationLanguageCode: String
    let level: Int
    let title: String
    let cards: [Card]

    static let cardsPerWallpaper = 2

    // Randomly partition the entire deck; every card is represented in the album.
    func wallpaperPairs() -> [[Card]] {
        let shuffled = cards.shuffled()
        return stride(from: 0, to: shuffled.count, by: Self.cardsPerWallpaper).map { i in
            var pair = Array(shuffled[i..<min(i + Self.cardsPerWallpaper, shuffled.count)])
            if pair.count == 1 && shuffled.count > 1 { pair.append(shuffled[0]) }
            return pair
        }
    }

    // Include the vocabulary content so a changed deck invalidates its cached images.
    var contentSignature: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let encoded = (try? encoder.encode(cards))?.base64EncodedString() ?? ""
        return "album-layout-v1:" + id + ":" + language + ":" + String(level) + ":" + encoded
    }

    static func bundled() throws -> [Deck] {
        guard let root = Bundle.main.resourceURL else { return [] }
        let urls = try FileManager.default.contentsOfDirectory(at: root.appendingPathComponent("decks", isDirectory: true), includingPropertiesForKeys: nil).filter { $0.pathExtension == "json" }
        return try urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.map {
            let deck = try JSONDecoder().decode(Deck.self, from: Data(contentsOf: $0))
            guard deck.schemaVersion == 1 else { throw NSError(domain: "LockLex", code: 3, userInfo: [NSLocalizedDescriptionKey: "Unsupported deck schema."]) }
            return deck
        }
    }

    static func selected(defaults: UserDefaults = .standard) throws -> Deck {
        let decks = try bundled()
        let id = defaults.string(forKey: "deckID")
        guard let deck = decks.first(where: { $0.id == id }) ?? decks.first else {
            throw NSError(domain: "LockLex", code: 1, userInfo: [NSLocalizedDescriptionKey: "No bundled decks found."])
        }
        return deck
    }
}
