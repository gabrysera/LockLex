# iOS testing without an iPhone

## GitHub Actions (recommended for Linux)

Open the repository Actions tab and select **iOS build and simulator tests**.
The workflow starts on iOS/deck changes and pull requests, or can be run manually using **Run workflow**. It uses standard macOS runners and needs no Apple account, provisioning profile, or repository secrets.

Two jobs run independently:

- **simulator**: generates the project, validates the deck, boots an available iPhone, builds the SwiftUI app, runs XCTest unit and UI tests, and saves visual evidence.
- **device-compile**: compiles the Release app against the physical-device SDK without signing; it detects architecture/SDK compilation problems, then packages and structurally validates an unsigned IPA. Download the **LockLex-iOS-unsigned** artifact and follow the [sideloading guide](IOS_SIDELOADING.md) to sign it before installation.

Download **locklex-ios-simulator** from the workflow run's artifacts. It includes the Xcode result bundle, full build log, exported attachments (if supported by the installed Xcode), and a main-screen screenshot if tests passed. Attachments include three daily wallpapers for each of three screen aspect ratios and an App Intent wallpaper. Exported filenames can be UUIDs; check the export manifest for attachment names. XCTest screenshots document the app, not the actual system lock screen. Use the images to inspect Georgian glyphs, typography, spacing, and clock clearance. Pixel checks detect blank images but cannot establish correct glyph shaping or readable visual layout.

## Automated coverage

- Bundled Georgian Level 1 JSON, 30-card deck.
- Thirty days of rotation; no adjacent overlap for the starter deck; all cards appear in each three-day cycle.
- Local civil dates across daylight saving time.
- Selected deck and fallback.
- Wallpaper PNG dimensions, visible pixels, decodability and changes across days at SE, iPhone 13 and Pro Max proportions.
- App Intent PNG generation and direct invocation of perform().
- Launch, default selection, wallpaper preview, setup instructions and relaunch in the iPhone simulator.

The simulator job picks an available runtime dynamically. It may not be an iPhone 13; rendering tests explicitly cover its aspect ratio independently of the simulated hardware.

## Run locally on macOS

From the repository root:

```sh
cd ios
xcodegen generate
xcrun simctl list devices available
xcodebuild test -project LockLex.xcodeproj -scheme LockLex \
  -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

On Linux, use the GitHub Actions run instead.

## Physical-device release gate

Simulator tests do not prove that a personal automation runs while a phone is locked. Before release, use a physical iPhone to verify:

1. Install a signed build; open LockLex and verify the preview.
2. Create a Shortcuts automation that calls Get Daily Wallpaper and then Set Wallpaper Photo for the lock screen only; choose Run Immediately and disable previews if available.
3. Test manual execution, then schedule it a few minutes ahead and lock the device. Check that the wallpaper changes without opening LockLex, without a prompt, and without changing the home screen.
4. Repeat after the date changes, in airplane mode, after reboot (including after first unlock), and with a different clock/notification layout. Verify readable Georgian glyphs and that all ten cards fit.
5. With a passcode enabled, wake the locked phone without authenticating (avoid Face ID or Touch ID) and verify that the vocabulary is readable on the lock screen. Opening the numeric passcode keypad may obscure it; that protected system interface is not controlled by LockLex.
6. Disable the automation and confirm no future update occurs.

No simulator result can substitute for this final end-to-end system test. The unsigned IPA must be signed by a sideloading tool or a proper Apple distribution process before installation.
