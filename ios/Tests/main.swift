import Foundation
for filename in ["georgian-1.json", "turkish-1.json", "turkish-2.json"] {
    let deck = try JSONDecoder().decode(Deck.self, from: Data(contentsOf: URL(fileURLWithPath: "decks/" + filename)))
    let utc = TimeZone(secondsFromGMT: 0)!
    let first = Date(timeIntervalSince1970: 0)
    let batches = (0..<15).map { deck.dailyCards(on: first.addingTimeInterval(Double($0) * 86400), timeZone: utc) }
    precondition(batches.allSatisfy { $0.count == 2 })
    precondition(Set(batches.flatMap { $0 }.map(\.id)).count == 30)
    precondition(batches[0] == deck.dailyCards(on: first.addingTimeInterval(80000), timeZone: utc))
    precondition(batches[0] == deck.dailyCards(on: first.addingTimeInterval(15 * 86400), timeZone: utc))
    precondition(batches[14] == deck.dailyCards(on: first.addingTimeInterval(-1), timeZone: utc))
    precondition(batches[1] == deck.dailyCards(on: first.addingTimeInterval(82800), timeZone: TimeZone(secondsFromGMT: 7200)!))
    let suite = "LockLex.test." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    var previous: [Card] = []
    for _ in 0..<100 {
        let pair = deck.randomCards(excluding: previous)
        precondition(pair.count == 2 && Set(pair.map(\.id)).count == 2)
        precondition(pair.allSatisfy { deck.cards.contains($0) })
        precondition(Set(pair.map(\.id)) != Set(previous.map(\.id)))
        deck.remember(pair, defaults: prefs)
        precondition(deck.previewCards(defaults: prefs) == pair)
        previous = pair
    }
    prefs.removePersistentDomain(forName: suite)
    print("PASS: \(filename) preview and random pairs")
}
