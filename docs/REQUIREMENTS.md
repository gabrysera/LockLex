# Product requirements — v0.1

## Goal
Passive language exposure every time a person wakes their locked phone, before entering a passcode or authenticating. No unlocking or opening the app required to read the vocabulary. The system passcode keypad itself is outside app control and may obscure the wallpaper.

## MVP (in scope)
- Android and iOS phones; full lock screen wallpaper, not a widget.
- Minimal single-screen UI: language, level, preview, activation/setup instructions.
- Built-in Georgian Level 1 deck: simple words, greetings, numbers, and useful short sentences. Two cards per wallpaper (fewer if the deck is smaller).
- Georgian script, optional romanization, English translation. Use dark background and leave room for clock/system controls.
- Android selects two random distinct cards per refresh. iOS creates a randomly paired album covering the whole deck.
- Fully offline. No account, backend, telemetry, ads or third-party service.
- Android: apply to lock screen only, explicit enable/disable, hourly periodic WorkManager job, best-effort cadence.
- iOS: create and maintain a dedicated Photos album using PhotoKit. Users select that album as a Photo Shuffle wallpaper once; iOS controls rotation. No private API or widget.
- MIT license; human-readable, versioned deck data. No dependency on Anki.

## Out of scope for first version
Accounts, social features, audio, reminders, quizzes, paid features, deck editing, custom font/theme options, spaced repetition, Anki import/sync, app store publication.

## Deck schema v1
A JSON object: `schemaVersion` (1), `id` (stable string), `language`, `languageCode` (BCP 47), `translationLanguageCode`, `level` (positive integer), `title`, `cards` (nonempty array). Each card contains `id` (unique within deck), `front` (target-language text), `back` (translation), optional `reading` (pronunciation). One built-in deck per language/level for MVP. The iOS album uses randomized pairs; Android samples random pairs per refresh.

## Acceptance criteria (device tests pending)
- Fresh install works in airplane mode and displays Georgian Level 1.
- Android refreshes use two distinct cards and avoid the previous exact pair. iOS album images cover all cards with no duplicate card within a pair.
- The app previews two readable cards with matching meanings, and the system wallpaper shows a generated pair on the illuminated full lock screen while the phone remains locked, before authentication. Verify with a passcode enabled and without completing biometric authentication.
- Android home-screen wallpaper remains unchanged; periodic work survives app closure and normal reboot, subject to system limitations; disable cancels future work.
- iOS album creation and replacement succeed; Photo Shuffle on lock displays generated images without opening the app. Verify changing the saved deck updates an already configured shuffle.
- Test multiple phone sizes, Georgian glyph coverage, cropping, system clock/notifications, album membership changes and denied Photos access.

## Future optional Anki compatibility
1. Keep the generic card/deck model independent of Anki. The app remains usable with built-in decks.
2. Introduce a local importer with validated JSON or CSV and explicit front/back/reading field mapping.
3. Implement `.apkg` import using a reviewed parser for supported archive/database versions. Handle multiple note types and templates; sanitize rich text, ignore or safely extract media, reject unsafe archives, preserve source note/card identifiers and avoid duplicates. Make supported formats explicit.
4. Consider an optional AnkiConnect desktop integration or other supported synchronization approach later. Do not promise AnkiWeb synchronization until permissions and protocols are verified. Keep imports read-only by default and avoid touching scheduling/review history without explicit consent.
