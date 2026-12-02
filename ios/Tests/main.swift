import Foundation
let files = try FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: "decks"), includingPropertiesForKeys: nil)
for file in files where file.pathExtension == "json" {
    let deck = try JSONDecoder().decode(Deck.self, from: Data(contentsOf: file))
    let expectedCards = min(2, deck.cards.count)
    for _ in 0..<50 {
        let pairs = deck.wallpaperPairs()
        precondition(pairs.count == (deck.cards.count + 1) / 2)
        precondition(pairs.allSatisfy { $0.count == expectedCards && Set($0.map(\.id)).count == expectedCards })
        precondition(Set(pairs.flatMap { $0 }.map(\.id)) == Set(deck.cards.map(\.id)))
    }
    print("PASS: \(file.lastPathComponent) randomized album covers entire deck")
}
