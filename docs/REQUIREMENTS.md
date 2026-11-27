# Product requirements — v0.1

## Goal
Passive language exposure every time a person wakes their locked phone, before entering a passcode or authenticating. No unlocking or opening the app required to read the vocabulary. The system passcode keypad itself is outside app control and may obscure the wallpaper.

## MVP (in scope)
- Android and iOS phones; full lock screen wallpaper, not a widget.
- Minimal single-screen UI: language, level, preview, activation/setup instructions.
- Built-in Georgian Level 1 deck: simple words, greetings, numbers, and useful short sentences. Ten cards per wallpaper (fewer if the deck is smaller).
- Georgian script, optional romanization, English translation. Use dark background and leave room for clock/system controls.
- Stable selection within a local date; new batch each day, looping through the deck. For a non-multiple of ten, the last batch wraps to fill ten unique cards if the deck contains at least ten.
- Fully offline. No account, backend, telemetry, ads or third-party service.
- Android: apply to lock screen only, explicit enable/disable, periodic WorkManager job, best-effort cadence.
- iOS: return a PNG via an App Intent and use a user-configured daily Shortcuts automation to set the actual lock-screen wallpaper. No private API or widget. Manual setup is an unavoidable platform constraint.
- MIT license; human-readable, versioned deck data. No dependency on Anki.

## Out of scope for first version
Accounts, social features, audio, reminders, quizzes, paid features, deck editing, custom font/theme options, spaced repetition, Anki import/sync, app store publication.

## Deck schema v1
A JSON object: `schemaVersion` (1), `id` (stable string), `language`, `languageCode` (BCP 47), `translationLanguageCode`, `level` (positive integer), `title`, `cards` (nonempty array). Each card contains `id` (unique within deck), `front` (target-language text), `back` (translation), optional `reading` (pronunciation). One built-in deck per language/level for MVP. The file order determines batches; date uses local Gregorian civil day since Unix epoch, batch index is floorMod(day, ceil(cardCount/10)).

## Acceptance criteria (device tests pending)
- Fresh install works in airplane mode and displays Georgian Level 1.
- The same local date yields the same cards; next day selects a new batch for the provided 30-card deck, and all cards appear within three days.
- The app previews ten readable cards with matching meanings, and the system wallpaper shows the same batch on the illuminated full lock screen while the phone remains locked, before authentication. Verify with a passcode enabled and without completing biometric authentication.
- Android home-screen wallpaper remains unchanged; periodic work survives app closure and normal reboot, subject to system limitations; disable cancels future work.
- iOS shortcut returns an image without opening the app, user can set lock screen only, and an unattended automation runs successfully while locked on tested devices.
- Test multiple phone sizes, Georgian glyph coverage, cropping, system clock/notifications, local-date changes and denied wallpaper access.

## Future optional Anki compatibility
1. Keep the generic card/deck model independent of Anki. The app remains usable with built-in decks.
2. Introduce a local importer with validated JSON or CSV and explicit front/back/reading field mapping.
3. Implement `.apkg` import using a reviewed parser for supported archive/database versions. Handle multiple note types and templates; sanitize rich text, ignore or safely extract media, reject unsafe archives, preserve source note/card identifiers and avoid duplicates. Make supported formats explicit.
4. Consider an optional AnkiConnect desktop integration or other supported synchronization approach later. Do not promise AnkiWeb synchronization until permissions and protocols are verified. Keep imports read-only by default and avoid touching scheduling/review history without explicit consent.
