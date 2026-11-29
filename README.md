# LockLex

Learn a language every time you look at your locked phone — no unlocking required. LockLex turns a deck of vocabulary, short sentences and numbers into a full-screen lock-screen wallpaper, refreshing the selection daily. No widgets, accounts, ads, backend, or Anki installation required.

**Status:** early source prototype (0.1.0). Native phone builds and wallpaper automation have not yet been validated on physical devices.

## MVP

1. Open LockLex and select a language and level (Georgian or Turkish, Level 1).
2. Preview today's ten cards, with original text, approximate pronunciation when available, and English meaning.
3. Enable daily lock-screen updates. Android applies the wallpaper directly; iOS requires a one-time Shortcuts automation.
4. Every local calendar day, a different batch of ten cards is selected; batches repeat after the deck is exhausted. Reopening the app on the same day does not change the selection.

Both beginner decks contain 30 cards (greetings, numbers 1–10, and everyday expressions). Turkish uses its original Latin-based alphabet without a separate phonetic transcription. The initial batch depends on the local date, not installation time. Pronunciations are approximate and the deck should be reviewed by a Georgian speaker before release.

## Build locally

### Android

- **Download a test APK** from [Android Actions](https://github.com/gabrysera/LockLex/actions/workflows/android.yml): open a successful run and download **LockLex-Android-build**. See [Android testing](docs/ANDROID_TESTING.md) for installation, emulator coverage and signing limitations.
- Android Studio, JDK 17, Android SDK 35, Gradle 8.9 (AGP 8.7.3).
- Open `android/` in Android Studio, sync Gradle and run on a device (Android 8.0+).
- No Gradle wrapper is included yet; if Gradle 8.9 is installed, run `cd android && gradle wrapper --gradle-version 8.9`, then `./gradlew assembleDebug`.
- Tap **Apply & enable daily rotation**. WorkManager schedules a periodic update about every 24 hours. Android battery restrictions or force-stop can delay or prevent updates; it is not an exact alarm. **Stop daily rotation** cancels future updates without restoring the previous wallpaper.

### iOS

- **Try on your iPhone without a paid developer account:** download the unsigned IPA from the [iOS Actions workflow](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml) and sign/install using a sideloading tool. See [installation instructions](docs/IOS_SIDELOADING.md). Real-device installation is not yet verified.
- macOS, Xcode 15+ (or a hosted macOS build environment), XcodeGen, iOS 17+.
- `cd ios && xcodegen generate` then open `LockLex.xcodeproj`. Select your signing team and change the placeholder bundle identifier if required. Run on a physical iPhone.
- Open LockLex once and select a deck. In Shortcuts, create a **Time of Day** personal automation (e.g. 07:00, daily, Run Immediately). Add **Get Daily Wallpaper** from LockLex, then **Set Wallpaper Photo**, passing the generated image into it. Select the desired lock screen and turn off preview if available. Run the shortcut manually once to grant permissions and verify the result.
- To stop rotation, disable/delete the automation in Shortcuts. iOS does not allow the app to silently set the system wallpaper itself. Action names/options and locked-device behavior must be checked on the actual iOS version.
- The vocabulary is intended to be readable on the illuminated lock screen before authentication. The system passcode keypad may blur or cover the wallpaper; LockLex cannot modify the authentication interface. The wallpaper has generous clock and bottom margins, but notifications, cropping, different clock styles and device sizes can obscure cards. Tune on physical phones.

## App icon

Both platforms use the same artwork in [`icon.png`](icon.png). XcodeGen prepares the 1024 × 1024 opaque iOS asset automatically; Gradle generates five Android launcher icon densities during each build. To update the icon, replace the shared PNG and rebuild. On iOS, regenerate the Xcode project first.

## Architecture

```
decks/          Shared, versioned JSON decks (single source of truth)
android/        Native Android app (Java, Canvas, WallpaperManager, WorkManager)
ios/            Native SwiftUI app (UIKit renderer, App Intents, XcodeGen)
docs/           Requirements and future Anki integration
tests/          Deck data validation
```

Native apps are used intentionally: wallpaper and scheduling are platform-specific. Both platforms consume the same simple deck format and use the same local-date batch algorithm. No runtime network calls or user data collection. The code is original; no reference project was cloned.

## Tests

```sh
python3 tests/test_decks.py
swiftc ios/LockLex/Deck.swift ios/Tests/main.swift -o /tmp/locklex-deck-test
/tmp/locklex-deck-test
```

Run these from the repository root. For automated iOS compilation, XCTest, simulator screenshots and sample wallpapers, see [iOS testing](docs/IOS_TESTING.md) and the [Actions workflow](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml). For automated Android APK/AAB builds and instrumented emulator tests, see [Android testing](docs/ANDROID_TESTING.md). Real-device wallpaper automation still needs verification.

## Roadmap

- Verify device rendering and daily automation; handle background/locked execution failures.
- Review Georgian content and add more languages and levels through deck files.
- Add local deck import (JSON/CSV), then optional Anki `.apkg` import. Native decks will remain fully usable without Anki.
- Consider optional spaced repetition and Anki sync only after the minimal app works reliably. See [requirements](docs/REQUIREMENTS.md).

## References

- [Git Wallpaper](https://github.com/lucasmarujo/git-android-wallpaper): reference for the App Intent → Shortcuts → wallpaper architecture, not copied code.
- [Android WallpaperManager](https://developer.android.com/reference/android/app/WallpaperManager)
- [Android WorkManager](https://developer.android.com/develop/background-work/background-tasks/persistent)
- [Apple App Intents](https://developer.apple.com/documentation/appintents)

## License

MIT. Contributions welcome. See [LICENSE](LICENSE).
