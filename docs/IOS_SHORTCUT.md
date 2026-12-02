# LockLex iOS shortcut

The app provides an App Intent named **Get Daily Wallpaper**. It renders two random cards from the last saved deck on every invocation, without opening LockLex. The exact previous pair is excluded when possible. The action name is retained for compatibility. Apple's **Set Wallpaper Photo** action performs the actual wallpaper change.

## User experience

The main screen contains the language and difficulty pickers, Save selection, a wallpaper preview and a single wallpaper action. First-time setup imports the shared shortcut, applies the wallpaper and guides the user through the daily automation. A successful callback opens the scheduling step. Tap Done — updates enabled only after actually creating the automation. The app cannot inspect Apple's automation schedule. Afterwards no extra setup is needed when changing languages; the saved deck is used on the next scheduled run. Apply wallpaper now is optional. There is no wallpaper settings menu, manual photo export, reset button or persistent status message. To change or stop scheduling, use Apple's Shortcuts app.

## Create the shortcut on a physical iPhone

1. Install and launch LockLex, choose a language and level, and save.
2. Open Shortcuts, create a new shortcut and name it exactly **LockLex**.
3. Add **Get Daily Wallpaper** from LockLex. Add **Set Wallpaper Photo** and pass the first action's output as the image. Select the lock screen, not the home screen; turn off preview if the OS offers it.
4. Save and run manually. Grant any requested permissions and confirm that the lock wallpaper changes and the home wallpaper does not.
5. In LockLex tap Apply wallpaper now (or Run LockLex shortcut from setup). Confirm Shortcuts returns to LockLex. A successful callback means the shortcut completed; the system wallpaper must still be checked.
6. Create a Time of Day personal automation with Run Immediately, selecting LockLex. Test while locked. For hourly updates on iOS 26, add one daily trigger per desired hour. There is no native hourly or screen-wake trigger. Avoid long Wait loops.

## Publish a reusable install link

The shared [LockLex shortcut](https://www.icloud.com/shortcuts/2c83105c3d344888b89c5f7a76a9613d) is configured as LockLexShortcutInstallURL in ios/project.yml. Users can tap Add LockLex shortcut during onboarding and approve Apple's import prompt. The maintainer supplied the link from their iPhone; importing and running it on a second device remains to be verified, including when the app is sideloaded under a different signing identity. If import fails, follow the manual creation steps above. Do not use Git Wallpaper's import link; it points to another app's intent.

The reference Git Wallpaper project also offers an automation import link on iOS 27+, according to its README. LockLex supports iOS 17+ and does not yet publish a shared automation link. Use the manual scheduling instructions on all supported versions until a separately verified automation is available. Once verified, add its distinct iCloud URL as LockLexAutomationInstallURL under the app target's info.properties in ios/project.yml. The app only offers this import on iOS 27 or newer; test the actual version and share link on a second device.

## Tests and limits

CI checks the callback URL, its response parsing and URL scheme registration, and renders wallpapers using the saved deck. Simulator and Appetize testing do not establish that Shortcuts can change a physical lock screen while locked.

Reference implementation: https://github.com/lucasmarujo/git-android-wallpaper (MIT, Lucas Marujo). LockLex uses the same public App Intents and x-callback-url architecture with its own code and shortcut name.
