# LockLex Photo Shuffle

The iOS Photos variant uses PhotoKit to create one dedicated LockLex album. Saving a deck generates randomly paired wallpaper images covering all vocabulary: 15 images for a 30-card deck. iOS, not LockLex, selects the image shown on each lock.

## First setup

1. Choose language and difficulty and tap Save selection.
2. Grant full Photos access so the app can create and modify its album. Limited or add-only access cannot reliably manage a dedicated album.
3. Open iPhone Settings → Wallpaper → Add New Wallpaper → Photo Shuffle.
4. Choose Album → LockLex, Shuffle Frequency → On Lock, then Use Album and Add. Customize the home screen separately if desired.

Apple provides no public API to select the system wallpaper album on behalf of the user. See [Apple wallpaper instructions](https://support.apple.com/102638).

## Later changes

Save another deck to replace the membership of the same album, preserving its identifier. LockLex caches generated asset IDs per deck and reuses them if the deck content and images are unchanged. It does not delete assets from the Photos library; generated images remain in Recents and can sync through the user's own iCloud Photos settings. Avoid adding personal photos to the dedicated album; a save replaces its membership but never deletes those photos from the library.

Wallpapers are rendered at the device's exact native portrait pixel resolution, with typography scaled to fit the display width. A renderer version and native dimensions invalidate older cached wallpapers on the next Save selection; the album identifier is preserved. This reduces unnecessary scaling but cannot override iOS Photo Shuffle's per-image crop decisions.

The preview is a sample pair, not a prediction of the system's next image. iOS controls the shuffle order and may repeat images. Whether an existing Photo Shuffle wallpaper automatically picks up album membership changes is a physical-device release gate, not a guaranteed API behavior. If the previous deck keeps appearing, use **Photo Shuffle setup and help** in LockLex to find the steps to select the album again.

If access is denied or limited, grant full access in Settings → Apps → LockLex Photos → Photos, then save again. If the album is deleted, saving creates another and shows the one-time selection instructions again. The app uses only the album identifier it created, never looks through unrelated photos, and does not upload data.
