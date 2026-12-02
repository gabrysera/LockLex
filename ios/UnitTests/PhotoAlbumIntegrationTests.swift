#if targetEnvironment(simulator)
import Photos
import XCTest
@testable import LockLex

final class PhotoAlbumIntegrationTests: XCTestCase {
    @MainActor func testSwitchingDecksReplacesAlbumContentsAndReusesPhotos() async throws {
        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized else {
            XCTFail("Grant Photos access to org.locklex.app.photos on the test simulator before running this test.")
            return
        }
        // Separate preferences keep the test album independent of the interactive app.
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "LockLex.PhotoAlbumIntegrationTests"))
        let publisher = PhotoAlbum(defaults: defaults)
        let solo = deck("solo", count: 1)
        let trio = deck("trio", count: 3)

        let albumID = try await publisher.publish(solo)
        let initial = try assetIDs(in: albumID)
        XCTAssertEqual(initial.count, 1)
        let screen = Wallpaper.nativePixelSize
        let photos = PHAsset.fetchAssets(withLocalIdentifiers: Array(initial), options: nil)
        XCTAssertEqual(photos.firstObject?.pixelWidth, Int(screen.width))
        XCTAssertEqual(photos.firstObject?.pixelHeight, Int(screen.height))

        let changedID = try await publisher.publish(trio)
        XCTAssertEqual(changedID, albumID)
        let changed = try assetIDs(in: albumID)
        XCTAssertEqual(changed.count, 2)
        XCTAssertTrue(changed.isDisjoint(with: initial))

        // A fresh publisher must recover the identifiers from persistent state.
        let restoredID = try await PhotoAlbum(defaults: defaults).publish(solo)
        XCTAssertEqual(restoredID, albumID)
        XCTAssertEqual(try assetIDs(in: albumID), initial)
    }

    private func assetIDs(in albumID: String) throws -> Set<String> {
        let albums = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [albumID], options: nil)
        let album = try XCTUnwrap(albums.firstObject)
        let assets = PHAsset.fetchAssets(in: album, options: nil)
        return Set((0..<assets.count).map { assets.object(at: $0).localIdentifier })
    }

    private func deck(_ id: String, count: Int) -> Deck {
        let cards = (1...count).map {
            Card(id: "\(id)-\($0)", front: "\(id) \($0)", back: "Translation \($0)", reading: nil)
        }
        return Deck(schemaVersion: 1, id: id, language: "Test", languageCode: "en",
                    translationLanguageCode: "en", level: 1, title: id, cards: cards)
    }
}
#endif
