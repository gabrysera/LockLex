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
            XCTAssertEqual(batch.count, 2)
            XCTAssertEqual(Set(batch.map(\.id)).count, 2)
            if i > 0 { XCTAssertTrue(Set(batch.map(\.id)).isDisjoint(with: Set(batches[i-1].map(\.id)))) }
            if i >= 15 { XCTAssertEqual(batch, batches[i-15]) }
        }
        XCTAssertEqual(Set(batches.prefix(15).flatMap { $0 }.map(\.id)), Set(deck.cards.map(\.id)))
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
        XCTAssertEqual(Set([a,b,c].flatMap { deck.dailyCards(on: $0, timeZone: zone) }.map(\.id)).count, 6)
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
        let suite = "LockLex.test." + UUID().uuidString
        let prefs = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { prefs.removePersistentDomain(forName: suite) }
        let date = Date(timeIntervalSince1970: 1767225600)
        prefs.set("ka-1", forKey: "deckID")
        let georgian = try GetDailyWallpaper.wallpaperFile(date: date, defaults: prefs)
        let ka = try Deck.selected(defaults: prefs)
        XCTAssertEqual(ka.lastPair(defaults: prefs).count, 2)
        prefs.set("tr-2", forKey: "deckID")
        let deck = try Deck.selected(defaults: prefs)
        XCTAssertEqual(deck.id, "tr-2")
        var previous: [Card] = []
        var previousPNG = georgian.data
        for _ in 0..<10 {
            let result = try GetDailyWallpaper.wallpaperFile(date: date, defaults: prefs)
            let pair = deck.lastPair(defaults: prefs)
            XCTAssertEqual(pair.count, 2)
            XCTAssertEqual(Set(pair.map(\.id)).count, 2)
            XCTAssertTrue(pair.allSatisfy { deck.cards.contains($0) })
            XCTAssertNotEqual(Set(pair.map(\.id)), Set(previous.map(\.id)))
            XCTAssertNotEqual(result.data, previousPNG)
            XCTAssertEqual(result.data, Wallpaper.render(deck, date: date, cards: pair).pngData())
            XCTAssertEqual(deck.previewCards(on: date, defaults: prefs), pair)
            previous = pair
            previousPNG = result.data
        }
        XCTAssertEqual(ka.lastPair(defaults: prefs).count, 2)
    }

    func testShortcutURLAndCallbacks() throws {
        let token = "test-token"
        let url = WallpaperShortcut.runURL(token: token)
        XCTAssertEqual(url.scheme, "shortcuts")
        XCTAssertEqual(url.host, "x-callback-url")
        XCTAssertEqual(url.path, "/run-shortcut")
        let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(items.first { $0.name == "name" }?.value, "LockLex")
        func callback(_ name: String) throws -> URL {
            let value = try XCTUnwrap(items.first { $0.name == name }?.value)
            return try XCTUnwrap(URL(string: value))
        }
        XCTAssertEqual(WallpaperShortcut.outcome(from: try callback("x-success"), pendingToken: token), .success)
        XCTAssertEqual(WallpaperShortcut.outcome(from: try callback("x-cancel"), pendingToken: token), .cancelled)
        var failure = try XCTUnwrap(URLComponents(url: callback("x-error"), resolvingAgainstBaseURL: false))
        failure.queryItems?.append(URLQueryItem(name: "errorMessage", value: "Missing shortcut & permission"))
        XCTAssertEqual(WallpaperShortcut.outcome(from: try XCTUnwrap(failure.url), pendingToken: token), .failed("Missing shortcut & permission"))
        XCTAssertNil(WallpaperShortcut.outcome(from: try callback("x-success"), pendingToken: "wrong"))
        XCTAssertNil(WallpaperShortcut.outcome(from: try callback("x-success"), pendingToken: ""))
        XCTAssertNil(Bundle.main.object(forInfoDictionaryKey: "NSPhotoLibraryAddUsageDescription"))
        XCTAssertEqual(WallpaperShortcut.installURL?.absoluteString, "https://www.icloud.com/shortcuts/2c83105c3d344888b89c5f7a76a9613d")
        XCTAssertNil(WallpaperShortcut.sharedLink(nil))
        XCTAssertNil(WallpaperShortcut.sharedLink("https://example.com/shortcuts/test"))
        XCTAssertNotNil(WallpaperShortcut.sharedLink("https://www.icloud.com/shortcuts/test"))
        XCTAssertNil(WallpaperShortcut.automationLink("https://www.icloud.com/shortcuts/test", majorVersion: 26))
        XCTAssertNotNil(WallpaperShortcut.automationLink("https://www.icloud.com/shortcuts/test", majorVersion: 27))
        XCTAssertNil(WallpaperShortcut.automationLink(nil, majorVersion: 27))
        let types = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]])
        XCTAssertTrue(types.contains { ($0["CFBundleURLSchemes"] as? [String])?.contains("locklex") == true })
    }

    @MainActor func testAllDecksHaveLegibleRowsAndClearClockArea() throws {
        let date = Date(timeIntervalSince1970: 1767225600)
        for deck in try Deck.bundled() {
            for offset in 0..<3 {
                let day = date.addingTimeInterval(Double(offset) * 86400)
                let image = Wallpaper.render(deck, date: day, screenSize: CGSize(width: 390, height: 844))
                let cg = try XCTUnwrap(image.cgImage)
                let w = 108, h = 234
                var pixels = [UInt8](repeating: 0, count: w * h * 4)
                let rendered = pixels.withUnsafeMutableBytes { buffer -> Bool in
                    guard let ctx = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                              bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                    ctx.translateBy(x: 0, y: CGFloat(h))
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
                    return true
                }
                XCTAssertTrue(rendered)
                // Bright text, not low-contrast separators; inspect each card's region.
                func brightCount(_ lower: Int, _ upper: Int) -> Int {
                    var count = 0
                    for y in lower..<upper {
                        for x in 0..<w {
                            let i = (y * w + x) * 4
                            if pixels[i] > 100 && pixels[i + 1] > 100 && pixels[i + 2] > 100 { count += 1 }
                        }
                    }
                    return count
                }
                // Core Graphics orientation is normalized by locating the clear clock band.
                let topIsFirst = brightCount(0, Int(Double(h) * 0.24)) == 0
                func rowBright(_ from: Int, _ to: Int) -> Int {
                    topIsFirst ? brightCount(from, to) : brightCount(h - to, h - from)
                }
                XCTAssertEqual(rowBright(0, Int(Double(h) * 0.24)), 0, deck.id)
                for row in 0..<2 {
                    let from = Int(Double(h) * (0.30 + Double(row) * 0.275))
                    let to = Int(Double(h) * (0.30 + Double(row + 1) * 0.275))
                    XCTAssertGreaterThan(rowBright(from, to), 4, "\(deck.id) row \(row)")
                }
                XCTAssertEqual(rowBright(Int(Double(h) * 0.87), h), 0, deck.id)
                let png = try XCTUnwrap(image.pngData())
                let attachment = XCTAttachment(data: png, uniformTypeIdentifier: UTType.png.identifier)
                attachment.name = "design-\(deck.id)-day-\(offset + 1).png"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }
}
