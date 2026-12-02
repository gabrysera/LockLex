# LockLex

Learn a language every time you look at your locked phone — no unlocking required. LockLex turns a deck of vocabulary, short sentences and numbers into a full-screen lock-screen wallpaper, showing up to two vocabulary cards at a time. No widgets, accounts, ads, backend, or Anki installation required.

**Status:** early source prototype (0.1.0). This branch is the iOS Photo Shuffle experiment; physical-device album refresh behavior remains unverified.


## Contribute

LockLex is a free and open-source project, released under the MIT license. The goal is to keep language learning accessible to everyone, without ads, subscriptions, paywalls or accounts.

Contributions are welcome, whether or not you are a developer:

- Add new languages and levels using the shared JSON format in [`decks/`](decks/).
- Review vocabulary, translations and pronunciation, especially if you are a native speaker.
- Improve the Android or iOS app, accessibility, wallpaper layout and automated tests.
- Test on real devices, report bugs and suggest improvements.
- Share LockLex with other language learners.

To get started, [open an issue](https://github.com/gabrysera/LockLex/issues) or fork the repository and submit a pull request. For larger changes, please discuss your idea in an issue first. Deck contributions should use original or openly licensed content and pass `python3 tests/test_decks.py`. A deck can contain a single card. Keep the original text and the combined pronunciation/translation line within 48 units each. Wide and fullwidth characters count twice. Both app builds run the same [text check](tests/validate_deck_text.py) using Python 3.

## Support LockLex — help bring it to the App Store

I started LockLex because I wanted a simple, free and open-source way to learn languages from my phone's lock screen. I would love for other people to be able to use it too.

The main financial obstacle to publishing on the App Store is the [Apple Developer Program](https://developer.apple.com/programs/), which costs **US$99 per year** (or the local equivalent). As an independent developer, that recurring cost is currently difficult for me to cover.

**Initial funding goal: $99 for the first year of Apple Developer membership.** If the community can help cover that cost, I intend to submit LockLex to the App Store once it is ready. Continued support would help cover annual renewals. Publication is subject to Apple's review and approval.

Donations are entirely optional. LockLex is intended to remain free, open source and ad-free regardless of whether you contribute financially. If you would like to sponsor the project or help cover the membership fee, please [open an issue](https://github.com/gabrysera/LockLex/issues/new) to get in touch. A direct sponsorship link will be added once a funding account is set up. Please do not post personal or payment details in public issues.

Contributing code, language decks, testing or simply sharing the project is just as welcome. Thank you for helping make language learning more accessible!

## MVP

1. Open LockLex and select a language and level (Georgian Level 1 or Turkish Levels 1–2).
2. Choose a language and level, preview up to two cards and save your selection.
3. Enable automatic lock-screen updates. Android applies the wallpaper directly; iOS creates a dedicated LockLex album and requires one-time Photo Shuffle selection in Settings.
4. Android samples up to two distinct cards per update. On iOS, randomly paired cards cover the entire deck (15 wallpapers for 30 cards), and iOS controls the shuffle order.

Each deck contains 30 cards. Level 1 covers greetings, basic numbers and everyday expressions. Turkish Level 2 focuses on practical sentences with quantities, prices, times, ages and travel, with numbers written in words in both Turkish and English. Turkish uses its original Latin-based alphabet without a separate phonetic transcription. The preview shows a sample pair. Pronunciations are approximate and the deck should be reviewed by a Georgian speaker before release.

## Build locally

### Android

- **Download a test APK** from [Android Actions](https://github.com/gabrysera/LockLex/actions/workflows/android.yml): open a successful run and download **LockLex-Android-build**. See [Android testing](docs/ANDROID_TESTING.md) for installation, emulator coverage and signing limitations.
- Android Studio, JDK 17, Android SDK 35, Gradle 8.9 (AGP 8.7.3).
- Open `android/` in Android Studio, sync Gradle and run on a device (Android 8.0+).
- No Gradle wrapper is included yet; if Gradle 8.9 is installed, run `cd android && gradle wrapper --gradle-version 8.9`, then `./gradlew assembleDebug`.
- Tap **Apply & enable hourly rotation**. WorkManager schedules a periodic update about every hour. Android battery restrictions or force-stop can delay or prevent updates; it is not an exact alarm. **Stop hourly rotation** cancels future updates without restoring the previous wallpaper.

### iOS

- **Try on your iPhone without a paid developer account:** download the unsigned IPA from the [iOS Actions workflow](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml) and sign/install using a sideloading tool. See [installation instructions](docs/IOS_SIDELOADING.md). Real-device installation is not yet verified.
- macOS, Xcode 15+ (or a hosted macOS build environment), XcodeGen, iOS 17.1+.
- `cd ios && xcodegen generate` then open `LockLex.xcodeproj`. Select your signing team and change the placeholder bundle identifier if required. Run on a physical iPhone.
- Tap **Save selection** and grant full Photos access. LockLex generates wallpapers from the selected deck and creates a dedicated **LockLex** album. The app keeps the album identifier and reuses cached images when switching decks.
- Once, open Settings → Wallpaper → Add New Wallpaper → Photo Shuffle → Album → LockLex → On Lock → Use Album. Apple controls the actual wallpaper and shuffle frequency. Future saves replace album membership; whether the existing Photo Shuffle selection automatically sees changed membership must be tested on a real iPhone.
- Generated images remain in the Photos library even after they are removed from the album. LockLex does not delete photos from the library. See [Photo Shuffle setup](docs/IOS_PHOTOS.md).
- The vocabulary is intended to be readable on the illuminated lock screen before authentication. The system passcode keypad may blur or cover the wallpaper; LockLex cannot modify the authentication interface. The wallpaper has generous clock and bottom margins, but notifications, cropping, different clock styles and device sizes can obscure cards. Tune on physical phones.

## App icon

Both platforms use the same artwork in [`icon.png`](icon.png). XcodeGen prepares the 1024 × 1024 opaque iOS asset automatically; Gradle generates five Android launcher icon densities during each build. To update the icon, replace the shared PNG and rebuild. On iOS, regenerate the Xcode project first.

## Architecture

```
decks/          Shared, versioned JSON decks (single source of truth)
android/        Native Android app (Java, Canvas, WallpaperManager, WorkManager)
ios/            Native SwiftUI app (UIKit renderer, PhotoKit, XcodeGen)
docs/           Requirements and future Anki integration
tests/          Deck data validation
```

Native apps are used intentionally: wallpaper and scheduling are platform-specific. Both platforms consume the same deck format. iOS generates a randomized album; Android samples up to two cards per refresh. No runtime network calls or user data collection. The code is original; no reference project was cloned.

## Tests

```sh
python3 tests/test_decks.py
swiftc ios/LockLex/Deck.swift ios/Tests/main.swift -o /tmp/locklex-deck-test
/tmp/locklex-deck-test
```

Run these from the repository root. For automated iOS compilation, XCTest, simulator screenshots and sample wallpapers, see [iOS testing](docs/IOS_TESTING.md) and the [Actions workflow](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml). For automated Android APK/AAB builds and instrumented emulator tests, see [Android testing](docs/ANDROID_TESTING.md). Real-device Photo Shuffle behavior still needs verification.

## Roadmap

- Verify Photo Shuffle membership updates, lock-screen rendering and Android hourly rotation.
- Review Georgian content and add more languages and levels through deck files.
- Add local deck import (JSON/CSV), then optional Anki `.apkg` import. Native decks will remain fully usable without Anki.
- Consider optional spaced repetition and Anki sync only after the minimal app works reliably. See [requirements](docs/REQUIREMENTS.md).

## References

- [Android WallpaperManager](https://developer.android.com/reference/android/app/WallpaperManager)
- [Android WorkManager](https://developer.android.com/develop/background-work/background-tasks/persistent)
- [Apple PhotoKit](https://developer.apple.com/documentation/photokit)

## License

MIT. Contributions welcome. See [LICENSE](LICENSE).
