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

    // Use the local civil date, not elapsed hours, so DST does not shift the deck.
    func dailyCards(on date: Date = Date(), timeZone: TimeZone = .current) -> [Card] {
        guard !cards.isEmpty else { return [] }
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let components = local.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let midnight = utc.date(from: components)!
        let day = Int(floor(midnight.timeIntervalSince1970 / 86400))
        let count = (cards.count + 9) / 10
        let batch = ((day % count) + count) % count
        let start = batch * 10
        return (0..<min(10, cards.count)).map { cards[(start + $0) % cards.count] }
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

    static func selected() throws -> Deck {
        let decks = try bundled()
        let id = UserDefaults.standard.string(forKey: "deckID")
        guard let deck = decks.first(where: { $0.id == id }) ?? decks.first else {
            throw NSError(domain: "LockLex", code: 1, userInfo: [NSLocalizedDescriptionKey: "No bundled decks found."])
        }
        return deck
    }
}
