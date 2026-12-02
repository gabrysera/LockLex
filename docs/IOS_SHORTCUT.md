# LockLex iOS shortcut

The app provides an App Intent named **Get Daily Wallpaper**. It renders the last saved deck for the current date, without opening LockLex. Apple's **Set Wallpaper Photo** action performs the actual wallpaper change.

## User experience

The main screen guides language, level and enablement. The first setup screen installs or creates the shortcut and tests it. A successful callback opens the scheduling step; the user must confirm the real lock screen and enablement. The app cannot inspect Apple's automation schedule. After confirmation, the main button applies the saved deck immediately. The settings and help disclosure offers manual photo export, troubleshooting and reset. Resetting status does not delete Apple's automation.

## Create the shortcut on a physical iPhone

1. Install and launch LockLex, choose a language and level, and save.
2. Open Shortcuts, create a new shortcut and name it exactly **LockLex**.
3. Add **Get Daily Wallpaper** from LockLex. Add **Set Wallpaper Photo** and pass the first action's output as the image. Select the lock screen, not the home screen; turn off preview if the OS offers it.
4. Save and run manually. Grant any requested permissions and confirm that the lock wallpaper changes and the home wallpaper does not.
5. In LockLex tap Apply wallpaper now (or Run LockLex shortcut from setup). Confirm Shortcuts returns to LockLex. A successful callback means the shortcut completed; the system wallpaper must still be checked.
6. Create a daily Time of Day personal automation with Run Immediately, selecting the LockLex shortcut. Test while the physical device is locked, including after a language change.

## Publish a reusable install link

The shared [LockLex shortcut](https://www.icloud.com/shortcuts/2c83105c3d344888b89c5f7a76a9613d) is configured as LockLexShortcutInstallURL in ios/project.yml. Users can tap Add LockLex shortcut during onboarding and approve Apple's import prompt. The maintainer supplied the link from their iPhone; importing and running it on a second device remains to be verified, including when the app is sideloaded under a different signing identity. If import fails, follow the manual creation steps above. Do not use Git Wallpaper's import link; it points to another app's intent.

The reference Git Wallpaper project also offers an automation import link on iOS 27+, according to its README. LockLex supports iOS 17+ and does not yet publish a shared automation link. Use the manual scheduling instructions on all supported versions until a separately verified automation is available. Once verified, add its distinct iCloud URL as LockLexAutomationInstallURL under the app target's info.properties in ios/project.yml. The app only offers this import on iOS 27 or newer; test the actual version and share link on a second device.

## Tests and limits

CI checks the callback URL, its response parsing and URL scheme registration, and renders wallpapers using the saved deck. Simulator and Appetize testing do not establish that Shortcuts can change a physical lock screen while locked.

Reference implementation: https://github.com/lucasmarujo/git-android-wallpaper (MIT, Lucas Marujo). LockLex uses the same public App Intents and x-callback-url architecture with its own code and shortcut name.
