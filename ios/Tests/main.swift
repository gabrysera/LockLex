import Foundation
for filename in ["georgian-1.json", "turkish-1.json", "turkish-2.json"] {
    let deck = try JSONDecoder().decode(Deck.self, from: Data(contentsOf: URL(fileURLWithPath: "decks/" + filename)))
    for _ in 0..<50 {
        let pairs = deck.wallpaperPairs()
        precondition(pairs.count == 15)
        precondition(pairs.allSatisfy { $0.count == 2 && Set($0.map(\.id)).count == 2 })
        precondition(Set(pairs.flatMap { $0 }.map(\.id)) == Set(deck.cards.map(\.id)))
    }
    print("PASS: \(filename) randomized album covers entire deck")
}
