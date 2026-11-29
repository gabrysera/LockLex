import Foundation
for filename in ["georgian-1.json", "turkish-1.json", "turkish-2.json"] {
let data = try Data(contentsOf: URL(fileURLWithPath: "decks/" + filename))
let deck = try JSONDecoder().decode(Deck.self, from: data)
let utc = TimeZone(secondsFromGMT: 0)!
let first = Date(timeIntervalSince1970: 0)
let a = deck.dailyCards(on: first, timeZone: utc)
let b = deck.dailyCards(on: first.addingTimeInterval(86400), timeZone: utc)
let c = deck.dailyCards(on: first.addingTimeInterval(172800), timeZone: utc)
precondition(a.count == 10 && b.count == 10 && c.count == 10)
precondition(Set((a+b+c).map(\.id)).count == 30)
precondition(a == deck.dailyCards(on: first.addingTimeInterval(80000), timeZone: utc))
precondition(a == deck.dailyCards(on: first.addingTimeInterval(259200), timeZone: utc))
precondition(c == deck.dailyCards(on: first.addingTimeInterval(-1), timeZone: utc))
precondition(b == deck.dailyCards(on: first.addingTimeInterval(82800), timeZone: TimeZone(secondsFromGMT: 7200)!))
print("PASS: \(filename) Swift deck rotation, repeat, pre-epoch and local time zone")
}
