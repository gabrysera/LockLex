# iOS Photo Shuffle testing

The [iOS workflow](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml) runs simulator tests and compiles an unsigned physical iPhone IPA. Select the main_photos branch and download LockLex-iOS-unsigned. See [sideloading](IOS_SIDELOADING.md).

Automated tests cover randomized pairs, complete deck coverage, odd and small decks, cached metadata encoding, image dimensions and visible card pixels, and the minimal UI with a debug-only album publisher. The simulator UI test does not exercise Photos permission prompts or real album creation. Inspect rendered samples in locklex-ios-simulator.

## Physical-device release gate

1. Install the signed Photos variant on iOS 17.1 or newer. Save Georgian Level 1 and grant full Photos access. Verify that the LockLex album contains 15 generated images for the 30-card deck, each with two different cards.
2. In Settings → Wallpaper → Add New Wallpaper → Photo Shuffle select the LockLex album, On Lock and Use Album. Customize the home screen separately if desired.
3. Repeatedly lock and wake the phone without authenticating; confirm the vocabulary changes and is readable. Check clock, notifications and cropping.
4. Save Turkish Level 2. Confirm the album retains its identity and contains only the 15 new images. Without reselecting the album, repeatedly lock and wake. Check whether iOS uses the new deck; if not, record the failure and reselect the album.
5. Switch back to Georgian; verify the cached images are reused and no new photos are created. Save again, verify no duplicates. Test limited/denied access, then grant full access and retry. Delete the album manually and verify a save can recreate it.
6. Check offline operation, reboot, and home wallpaper behavior. The app never deletes Photos library assets; previous generated wallpapers may remain in Recents. No simulator result proves system Photo Shuffle behavior.
