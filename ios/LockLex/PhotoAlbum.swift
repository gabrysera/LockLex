import Foundation
import Photos
import UIKit

struct AlbumDeckCache: Codable {
    let signature: String
    let assetIDs: [String]
}

struct AlbumState: Codable {
    var albumID: String?
    var activeDeckID: String?
    var caches: [String: AlbumDeckCache] = [:]
}

enum AlbumError: LocalizedError {
    case permission, emptyDeck, render, update
    var errorDescription: String? {
        switch self {
        case .permission: return "Allow full Photos access in Settings → Apps → LockLex Photos → Photos to create and update your wallpaper album."
        case .emptyDeck: return "This deck has no vocabulary."
        case .render: return "Could not create the wallpaper images."
        case .update: return "Could not update the LockLex album. Please try again."
        }
    }
}

@MainActor protocol AlbumPublishing {
    func publish(_ deck: Deck) async throws -> String
}

@MainActor final class PhotoAlbum: AlbumPublishing {
    static let title = "LockLex"
    private let defaults: UserDefaults
    private let storageKey = "locklex.photoAlbum.v1"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private var state: AlbumState {
        get {
            guard let data = defaults.data(forKey: storageKey),
                  let saved = try? JSONDecoder().decode(AlbumState.self, from: data)
            else { return AlbumState() }
            return saved
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: storageKey) }
    }

    private func collection(_ id: String?) -> PHAssetCollection? {
        guard let id else { return nil }
        return PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [id], options: nil).firstObject
    }

    private func fetchAssets(_ ids: [String]) -> [PHAsset] {
        let found = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
        var assets: [PHAsset] = []
        found.enumerateObjects { asset, _, _ in assets.append(asset) }
        return assets
    }

    func publish(_ deck: Deck) async throws -> String {
        var access = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if access == .notDetermined {
            access = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
        guard access == .authorized else { throw AlbumError.permission }
        guard !deck.cards.isEmpty else { throw AlbumError.emptyDeck }

        var saved = state
        let existing = collection(saved.albumID)
        let screen = Wallpaper.nativePixelSize
        let signature = deck.contentSignature + ":" + Wallpaper.layoutVersion + ":\(Int(screen.width))x\(Int(screen.height))"
        let cache = saved.caches[deck.id]
        let reusable = cache?.signature == signature ? fetchAssets(cache?.assetIDs ?? []).filter { $0.pixelWidth == Int(screen.width) && $0.pixelHeight == Int(screen.height) } : []
        let useCache = cache?.signature == signature && !reusable.isEmpty && reusable.count == (cache?.assetIDs.count ?? 0)
        let images: [Data]
        if useCache {
            images = []
        } else {
            images = try deck.wallpaperPairs().map { pair in
                guard let data = Wallpaper.render(deck, cards: pair, pixelSize: screen).pngData() else { throw AlbumError.render }
                return data
            }
        }

        let snapshot = existing.map { PHAsset.fetchAssets(in: $0, options: nil) }
        var current: [PHAsset] = []
        snapshot?.enumerateObjects { asset, _, _ in current.append(asset) }
        let targetIDs = Set(reusable.map(\.localIdentifier))
        if let existing, useCache, Set(current.map(\.localIdentifier)) == targetIDs {
            saved.activeDeckID = deck.id
            state = saved
            return existing.localIdentifier
        }

        // Only change membership in the album that this app created. Never delete
        // any asset from the user's photo library or reuse an album by name alone.
        let remove = current.filter { !useCache || !targetIDs.contains($0.localIdentifier) }
        let currentIDs = Set(current.map(\.localIdentifier))
        let add = reusable.filter { !currentIDs.contains($0.localIdentifier) }
        var createdAlbumID: String?
        var createdAssetIDs: [String] = []
        var didRequest = false
        let albumTitle = Self.title
        try await PHPhotoLibrary.shared().performChanges {
            let request: PHAssetCollectionChangeRequest
            if let existing {
                guard let change = PHAssetCollectionChangeRequest(for: existing, assets: snapshot) else { return }
                request = change
            } else {
                request = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: albumTitle)
                createdAlbumID = request.placeholderForCreatedAssetCollection.localIdentifier
            }
            didRequest = true
            if !remove.isEmpty { request.removeAssets(remove as NSArray) }
            if useCache {
                if !add.isEmpty { request.addAssets(add as NSArray) }
            } else {
                var placeholders: [PHObjectPlaceholder] = []
                for image in images {
                    let creation = PHAssetCreationRequest.forAsset()
                    creation.addResource(with: .photo, data: image, options: nil)
                    if let placeholder = creation.placeholderForCreatedAsset {
                        placeholders.append(placeholder)
                        createdAssetIDs.append(placeholder.localIdentifier)
                    }
                }
                request.addAssets(placeholders as NSArray)
            }
        }
        guard didRequest, let albumID = existing?.localIdentifier ?? createdAlbumID,
              useCache || createdAssetIDs.count == images.count else { throw AlbumError.update }
        saved.albumID = albumID
        saved.activeDeckID = deck.id
        if !useCache {
            saved.caches[deck.id] = AlbumDeckCache(signature: signature, assetIDs: createdAssetIDs)
        }
        state = saved
        return albumID
    }
}

#if DEBUG
// UI tests use a predictable album ID. Integration tests exercise PhotoAlbum itself.
@MainActor struct TestPhotoAlbum: AlbumPublishing {
    func publish(_ deck: Deck) async throws -> String { "test-album" }
}
#endif
