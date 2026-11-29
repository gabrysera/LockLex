import XCTest
import UIKit
import AppIntents
import UniformTypeIdentifiers
@testable import LockLex

final class LockLexTests: XCTestCase {
    private let utc = TimeZone(secondsFromGMT: 0)!

    func testBundledDeckAndThirtyDayRotation() throws {
        let decks = try Deck.bundled()
        let deck = try XCTUnwrap(decks.first { $0.id == "ka-1" })
        XCTAssertEqual(deck.language, "Georgian")
        XCTAssertEqual(deck.level, 1)
        XCTAssertEqual(deck.cards.count, 30)
        let first = Date(timeIntervalSince1970: 0)
        let batches = (0..<30).map {
            deck.dailyCards(on: first.addingTimeInterval(Double($0) * 86400), timeZone: utc)
        }
        for (i, batch) in batches.enumerated() {
            XCTAssertEqual(batch.count, 10)
            XCTAssertEqual(Set(batch.map(\.id)).count, 10)
            if i > 0 { XCTAssertTrue(Set(batch.map(\.id)).isDisjoint(with: Set(batches[i-1].map(\.id)))) }
            if i >= 3 { XCTAssertEqual(batch, batches[i-3]) }
        }
        XCTAssertEqual(Set(batches.prefix(3).flatMap { $0 }.map(\.id)), Set(deck.cards.map(\.id)))
    }

    func testDSTDoesNotSkipABatch() throws {
        let deck = try XCTUnwrap(Deck.bundled().first { $0.id == "ka-1" })
        let zone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let a = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 7, hour: 12)))
        let b = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: a))
        let c = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: b))
        XCTAssertEqual(b.timeIntervalSince(a), 23 * 3600)
        XCTAssertEqual(Set([a,b,c].flatMap { deck.dailyCards(on: $0, timeZone: zone) }.map(\.id)).count, 30)
    }

    func testSelectedDeckFallsBackSafely() throws {
        let prefs = UserDefaults.standard
        let original = prefs.object(forKey: "deckID")
        defer {
            if let original { prefs.set(original, forKey: "deckID") }
            else { prefs.removeObject(forKey: "deckID") }
        }
        prefs.set("not-a-deck", forKey: "deckID")
        XCTAssertEqual(try Deck.selected().id, "ka-1")
        prefs.set("ka-1", forKey: "deckID")
        XCTAssertEqual(try Deck.selected().id, "ka-1")
    }

    @MainActor func testWallpaperDimensionsAndDailyImages() throws {
        let deck = try XCTUnwrap(Deck.bundled().first { $0.id == "ka-1" })
        // Use local noon so the sample days work regardless of runner time zone.
        let start = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 12)))
        let sizes: [(String, CGSize)] = [
            ("iphone-se", CGSize(width: 375, height: 667)),
            ("iphone-13", CGSize(width: 390, height: 844)),
            ("iphone-pro-max", CGSize(width: 430, height: 932))
        ]
        for (name, size) in sizes {
            var previous: Data?
            for day in 0..<3 {
                let date = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: day, to: start))
                let image = Wallpaper.render(deck, date: date, screenSize: size)
                let cg = try XCTUnwrap(image.cgImage)
                XCTAssertEqual(cg.width, 1080)
                XCTAssertLessThanOrEqual(abs(cg.height - Int((1080 * max(size.height / size.width, 1.8)).rounded())), 1)
                let png = try XCTUnwrap(image.pngData())
                XCTAssertGreaterThan(png.count, 10000)
                XCTAssertNotNil(UIImage(data: png))
                // Verify visible card pixels (not merely an empty, valid PNG).
                var pixel = [UInt8](repeating: 0, count: 4 * 108 * 240)
                let rendered = pixel.withUnsafeMutableBytes { buffer -> Bool in
                    guard let context = CGContext(data: buffer.baseAddress, width: 108, height: 240,
                        bitsPerComponent: 8, bytesPerRow: 108 * 4,
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                    context.draw(cg, in: CGRect(x: 0, y: 0, width: 108, height: 240))
                    return true
                }
                XCTAssertTrue(rendered)
                let bright = stride(from: 0, to: pixel.count, by: 4).filter { pixel[$0] > 100 && pixel[$0+1] > 100 && pixel[$0+2] > 100 }.count
                XCTAssertGreaterThan(bright, 50)
                if let previous { XCTAssertNotEqual(previous, png) }
                previous = png
                let attachment = XCTAttachment(data: png, uniformTypeIdentifier: UTType.png.identifier)
                attachment.name = "\(name)-day-\(day + 1).png"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }

    @MainActor func testAppIntentProducesPNGAndExecutes() async throws {
        let file = try GetDailyWallpaper.wallpaperFile()
        XCTAssertEqual(file.filename, "locklex.png")
        let image = try XCTUnwrap(UIImage(data: file.data))
        XCTAssertEqual(image.cgImage?.width, 1080)
        let attachment = XCTAttachment(data: file.data, uniformTypeIdentifier: UTType.png.identifier)
        attachment.name = "app-intent-wallpaper.png"
        attachment.lifetime = .keepAlways
        add(attachment)
        // Exercise the actual AppIntent entry point, not Shortcuts/SpringBoard.
        _ = try await GetDailyWallpaper().perform()
    }

    @MainActor func testIntentUsesLatestSavedDeck() throws {
        let prefs = UserDefaults.standard
        let original = prefs.object(forKey: "deckID")
        defer {
            if let original { prefs.set(original, forKey: "deckID") }
            else { prefs.removeObject(forKey: "deckID") }
        }
        let date = Date(timeIntervalSince1970: 1767225600)
        prefs.set("ka-1", forKey: "deckID")
        let georgian = try GetDailyWallpaper.wallpaperFile(date: date)
        prefs.set("tr-2", forKey: "deckID")
        let turkish = try GetDailyWallpaper.wallpaperFile(date: date)
        let deck = try Deck.selected()
        XCTAssertEqual(deck.id, "tr-2")
        XCTAssertTrue(deck.dailyCards(on: date).allSatisfy { $0.id.hasPrefix("tr-") })
        XCTAssertNotEqual(georgian.data, turkish.data)
        XCTAssertEqual(turkish.data, Wallpaper.render(deck, date: date).pngData())
        let tomorrow = date.addingTimeInterval(86400)
        XCTAssertTrue(deck.dailyCards(on: tomorrow).allSatisfy { $0.id.hasPrefix("tr-") })
        XCTAssertNotEqual(turkish.data, try GetDailyWallpaper.wallpaperFile(date: tomorrow).data)
    }
}
