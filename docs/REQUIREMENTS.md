# Product requirements — v0.1

## Goal
Passive language exposure every time a person wakes their locked phone, before entering a passcode or authenticating. No unlocking or opening the app required to read the vocabulary. The system passcode keypad itself is outside app control and may obscure the wallpaper.

## MVP (in scope)
- Android and iOS phones; full lock screen wallpaper, not a widget.
- Minimal single-screen UI: language, level, preview, save selection, activation/setup instructions. Available languages and levels come from the bundled deck metadata.
- Support every valid JSON deck bundled from `decks/`, regardless of language or level. Adding a valid deck must make its language and level available without language-specific application changes.
- Show two distinct cards in each preview and wallpaper when available. A deck with one card shows that card once. Each card contains one word or phrase, its translation and optional pronunciation.
- Render each card's original script, optional `reading`, and `back` translation, using the deck's `languageCode` and `translationLanguageCode` as language metadata. Do not assume a particular alphabet or translation language. Use a dark background and leave room for clock/system controls.
- Android samples up to two distinct cards per refresh. The iOS album covers the whole deck. For odd-sized decks with at least three cards, reuse a card from another image to complete the final pair.
- Fully offline. No account, backend, telemetry, ads or third-party service.
- Android: apply to lock screen only, explicit enable/disable, hourly periodic WorkManager job, best-effort cadence.
- iOS: create and maintain a dedicated Photos album using PhotoKit. Users select that album as a Photo Shuffle wallpaper once; iOS controls rotation. No private API or widget.
- MIT license; human-readable, versioned deck data. No dependency on Anki.

## Out of scope for first version
Accounts, social features, audio, reminders, quizzes, paid features, deck editing, custom font/theme options, spaced repetition, Anki import/sync, app store publication.

## Deck schema v1
Each JSON file describes one language and level using `schemaVersion` (1), a stable `id`, `language`, `languageCode` (BCP 47), `translationLanguageCode`, a positive integer `level`, `title` and a nonempty `cards` array. Each card has a unique `id` within its deck, `front`, `back` and an optional `reading`.

Both lines of card text must fit the contribution limit of 48 units each. The first line contains `front`. The second contains `back`, preceded by `reading` and the five-character separator `  ·  ` when a reading is present. Count Unicode code points after NFC normalization. Wide and fullwidth code points count twice. Control characters and line breaks are invalid.

## Acceptance criteria (device tests pending)
- Fresh install works in airplane mode and allows selecting, previewing and saving every language and level supplied by valid bundled decks.
- Adding a valid deck to `decks/` and rebuilding makes it available on both platforms without changes to language-specific application code.
- Verify a single-card deck shows one card in the preview and wallpaper. Two-card and larger decks show two distinct cards. Empty decks and text exceeding either line limit must fail the deck checks before packaging.
- Android refreshes avoid the previous exact pair whenever the deck contains more than two cards. iOS album images cover all cards with no duplicate card within a pair, including the final image of an odd-sized deck.
- The preview and illuminated lock screen show the expected number of readable cards with their matching meanings before authentication. Verify with a passcode enabled and without completing biometric authentication.
- Android home-screen wallpaper remains unchanged; periodic work survives app closure and normal reboot, subject to system limitations; disable cancels future work.
- iOS album creation and replacement succeed; Photo Shuffle on lock displays generated images without opening the app. Verify changing the saved deck updates an already configured shuffle.
- Test multiple phone sizes, glyph coverage and text layout for every language represented in `decks/`, cropping, system clock/notifications, album membership changes and denied Photos access.

## Future optional Anki compatibility
1. Keep the generic card/deck model independent of Anki. The app remains usable with built-in decks.
2. Introduce a local importer with validated JSON or CSV and explicit front/back/reading field mapping.
3. Implement `.apkg` import using a reviewed parser for supported archive/database versions. Handle multiple note types and templates; sanitize rich text, ignore or safely extract media, reject unsafe archives, preserve source note/card identifiers and avoid duplicates. Make supported formats explicit.
4. Consider an optional AnkiConnect desktop integration or other supported synchronization approach later. Do not promise AnkiWeb synchronization until permissions and protocols are verified. Keep imports read-only by default and avoid touching scheduling/review history without explicit consent.
