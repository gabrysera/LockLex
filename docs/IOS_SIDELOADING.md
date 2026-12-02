# Install LockLex on an iPhone without a paid developer account

LockLex's public GitHub Actions workflow compiles an arm64 device build and packages it into an **unsigned IPA**. You need a sideloading tool to sign it using your own Apple account; downloading the IPA alone will not install it. No Apple credentials are required by the repository or CI.

## Download

1. Open [iOS build and simulator tests](https://github.com/gabrysera/LockLex/actions/workflows/ios.yml).
2. Choose the latest successful run on main_photos. Check that both the simulator and device-compile jobs passed.
3. Under Artifacts, download **LockLex-iOS-unsigned** (sign in to GitHub if requested).
4. Unzip the outer artifact ZIP. Inside are `LockLex.ipa` and `LockLex.ipa.sha256`. Do not unzip the IPA itself.
5. Optionally verify on Linux: `sha256sum -c LockLex.ipa.sha256`. The checksum checks integrity, not the identity of the publisher.

## Install and sign

- Follow the [official SideStore documentation](https://docs.sidestore.io/) for your current iOS version and Linux setup. SideStore is a third-party tool, not part of LockLex.
- Once SideStore is installed and configured, transfer the IPA to your iPhone (e.g. save it in Files), then import it in SideStore and allow it to sign/install the app. Follow the tool's instructions for Developer Mode and Apple account trust if prompted.
- Free Apple account signing normally expires after seven days; refresh the app using SideStore before expiry. Account/app limits and refresh requirements depend on Apple's policies and the sideloading tool.
- LockLex does not collect Apple credentials. Only enter them into software you trust, and never post them or signing secrets in the repository.
- The app targets iOS 17.1 or newer. An IPA artifact is not a signed App Store or TestFlight release. The Photos variant uses a separate bundle identifier, org.locklex.app.photos, for side-by-side testing.

## Test the real lock screen

Open LockLex Photos, choose a deck and save. Grant full Photos access, select the generated LockLex album in Photo Shuffle, choose On Lock and test the real lock screen. See [Photo Shuffle setup](IOS_PHOTOS.md) and the [device checklist](IOS_TESTING.md#physical-device-release-gate). Report the iOS version, workflow run and error if installation or album setup fails. Do not share credentials or pairing files.
