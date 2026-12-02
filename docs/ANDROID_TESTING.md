# Android automated builds and emulator tests

Open [Android build and emulator tests](https://github.com/gabrysera/LockLex/actions/workflows/android.yml). Changes to Android, decks, artwork or the workflow trigger the CI; it can also run manually. No paid developer account or signing secrets are needed.

## Build artifacts

After the build job succeeds, download **LockLex-Android-build** from the run. Unzip the outer ZIP to obtain:

- `LockLex-debug.apk`: installable APK signed with the CI runner's debug key, for testing only.
- `LockLex-unsigned.aab`: unsigned release bundle for later store signing, not directly installable.
- `SHA256SUMS`: integrity checks for both files.

On Android, transfer the APK and open it in Files, allow installation from that source if prompted, or use `adb install LockLex-debug.apk`. Debug keys may differ between CI runs, so updates may require uninstalling the previous debug build (which deletes app data). Do not use this debug signature as a production distribution key.

## Emulator coverage

The matrix runs Android 11 (API 30) and Android 15 (API 35) with JDK 17, Gradle 8.9 and Android SDK 35. Instrumentation exercises:

- Bundled decks, two-card fallback rotation, random pairs and selection fallback.
- Wallpaper rendering, visible text pixels and distinct daily images.
- Packaged launcher icon.
- App launch, selectors and preview.
- Actual lock-only wallpaper application via WallpaperManager, checking that the home wallpaper ID is unchanged.
- Enabling periodic WorkManager work, persistence of enabled state across activity recreation, stopping work and preserving the existing wallpaper.

Artifacts contain instrumented test reports, logcat, wallpaper service diagnostics, sample wallpaper PNGs and best-effort screenshots of the app and screen after wake. The latter is not proof of a secure lock screen: no PIN is configured in CI. The tests verify work scheduling/cancellation, not a real 24-hour run.

## Run locally

With JDK 17, Gradle 8.9 and Android SDK 35 installed:

```sh
cd android
gradle :app:assembleDebug :app:bundleRelease :app:lintDebug
# Start an emulator or connect a test device first:
gradle :app:connectedDebugAndroidTest
```

Instrumentation changes the test device's lock-screen wallpaper and LockLex preferences. Prefer a disposable emulator.

## Physical-device gate

Install the debug APK on a real Android phone; confirm both cards appear before authentication on a PIN-protected lock screen, not only in the preview. Verify home wallpaper is unchanged, check clock/notification/cropping behavior, observe unattended rotation across an hourly refresh, reboot and battery restrictions, then disable scheduling. API 26 minimum support and OEM-specific behavior are not established by the current emulator matrix.
