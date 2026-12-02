import XCTest
import UIKit
@testable import LockLex

final class LockLexTests: XCTestCase {
    func testRandomPairsCoverAllCards() throws {
        for deck in try Deck.bundled() {
            for _ in 0..<50 {
                let pairs = deck.wallpaperPairs()
                XCTAssertEqual(pairs.count, (deck.cards.count + 1) / 2)
                XCTAssertEqual(Set(pairs.flatMap { $0 }.map(\.id)), Set(deck.cards.map(\.id)))
                for pair in pairs {
                    XCTAssertEqual(pair.count, min(2, deck.cards.count))
                    XCTAssertEqual(Set(pair.map(\.id)).count, pair.count)
                }
            }
        }
    }

    func testOddAndSmallDecks() throws {
        let original = try XCTUnwrap(Deck.bundled().first)
        for count in [0, 1, 2, 3, 5] {
            let deck = Deck(schemaVersion: original.schemaVersion, id: original.id,
                language: original.language, languageCode: original.languageCode,
                translationLanguageCode: original.translationLanguageCode, level: original.level,
                title: original.title, cards: Array(original.cards.prefix(count)))
            let pairs = deck.wallpaperPairs()
            XCTAssertEqual(pairs.count, (count + 1) / 2)
            XCTAssertEqual(Set(pairs.flatMap { $0 }.map(\.id)), Set(deck.cards.map(\.id)))
            XCTAssertTrue(pairs.allSatisfy { Set($0.map(\.id)).count == min(count, 2) })
            if count != original.cards.count { XCTAssertNotEqual(deck.contentSignature, original.contentSignature) }
        }
    }

    func testAlbumStateRoundTrip() throws {
        let state = AlbumState(albumID: "album", activeDeckID: "ka-1",
            caches: ["ka-1": AlbumDeckCache(signature: "signature", assetIDs: ["a", "b"])])
        let restored = try JSONDecoder().decode(AlbumState.self, from: JSONEncoder().encode(state))
        XCTAssertEqual(restored.albumID, "album")
        XCTAssertEqual(restored.activeDeckID, "ka-1")
        XCTAssertEqual(restored.caches["ka-1"]?.assetIDs, ["a", "b"])
        XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "NSPhotoLibraryUsageDescription"))
    }

    @MainActor func testAllDecksRenderTwoLegibleCards() throws {
        let sizes: [(String, CGSize)] = [
            ("SE", CGSize(width: 375, height: 667)),
            ("13", CGSize(width: 390, height: 844)),
            ("Max", CGSize(width: 430, height: 932))
        ]
        for deck in try Deck.bundled() {
            let pairs = deck.wallpaperPairs()
            for (name, size) in sizes {
                var previous: Data?
                for (index, pair) in pairs.prefix(3).enumerated() {
                    let image = Wallpaper.render(deck, cards: pair, screenSize: size)
                    let cg = try XCTUnwrap(image.cgImage)
                    XCTAssertEqual(cg.width, 1080)
                    XCTAssertLessThanOrEqual(abs(cg.height - Int((1080 * max(size.height / size.width, 1.8)).rounded())), 1)
                    let png = try XCTUnwrap(image.pngData())
                    XCTAssertGreaterThan(png.count, 10000)
                    XCTAssertNotNil(UIImage(data: png))
                    if let previous { XCTAssertNotEqual(previous, png) }
                    previous = png
                    let w = 108, h = 234
                    var pixels = [UInt8](repeating: 0, count: w * h * 4)
                    XCTAssertTrue(pixels.withUnsafeMutableBytes { buffer -> Bool in
                        guard let context = CGContext(data: buffer.baseAddress, width: w, height: h,
                            bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                        context.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
                        return true
                    })
                    func bright(_ low: Int, _ high: Int) -> Int {
                        var count = 0
                        for y in low..<high { for x in 0..<w {
                            let i = (y * w + x) * 4
                            if pixels[i] > 100 && pixels[i+1] > 100 && pixels[i+2] > 100 { count += 1 }
                        }}
                        return count
                    }
                    // Identify orientation by the larger clear clock margin.
                    let topIsFirst = bright(0, Int(Double(h) * 0.25)) == 0
                    func region(_ low: Double, _ high: Double) -> Int {
                        let a = Int(Double(h) * low), b = Int(Double(h) * high)
                        return topIsFirst ? bright(a,b) : bright(h-b,h-a)
                    }
                    XCTAssertEqual(region(0, 0.24), 0)
                    XCTAssertGreaterThan(region(0.30, 0.575), 4)
                    XCTAssertGreaterThan(region(0.575, 0.85), 4)
                    XCTAssertEqual(region(0.87, 1), 0)
                    let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
                    attachment.name = "\(deck.id)-\(name)-pair-\(index)"
                    attachment.lifetime = .keepAlways
                    add(attachment)
                }
            }
        }
    }
}
