import SwiftUI
import UIKit

@main struct LockLexApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

private let lexAccent = Color(red: 0.12, green: 0.40, blue: 0.34)

struct ContentView: View {
    @AppStorage("deckID") private var deckID = "ka-1"
    @State private var draftDeckID = "ka-1"
    @State private var decks: [Deck] = []
    @State private var error: String?
    @Environment(\.scenePhase) private var scenePhase
    @State private var date = Date()
    @State private var previewOpen = false
    @State private var message: String?
    @State private var showMessage = false
    @AppStorage("shortcutPendingToken") private var shortcutPendingToken = ""
    @AppStorage("shortcutHasCompleted") private var shortcutHasCompleted = false
    @State private var setupOpen = false
    @AppStorage("dailySetupConfirmed") private var dailySetupConfirmed = false
    @Environment(\.colorScheme) private var colorScheme
    private var accent: Color { colorScheme == .dark ? Color(red: 0.58, green: 0.79, blue: 0.71) : lexAccent }
    @Environment(\.openURL) private var openURL

    private var selected: Deck? { decks.first(where: { $0.id == draftDeckID }) ?? savedDeck }
    private var savedDeck: Deck? { decks.first(where: { $0.id == deckID }) ?? decks.first }
    private var hasChanges: Bool { selected?.id != savedDeck?.id }
    private var languages: [String] { Array(Set(decks.map(\.language))).sorted() }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let selected {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("A LITTLE EVERY DAY")
                                .font(.caption.weight(.semibold)).tracking(2).foregroundStyle(accent)
                            Text("Words to live with.")
                                .font(.system(.title, design: .serif).weight(.semibold))
                            Text(dailySetupConfirmed ? "Two words at a glance." : "Choose a deck and make your lock screen a daily lesson.")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                        Text("Language")
                            .font(.subheadline.weight(.semibold))
                        Picker("Language", selection: Binding(get: { selected.language }, set: { language in
                            if let first = decks.first(where: { $0.language == language }) { draftDeckID = first.id }
                        })) {
                            ForEach(languages, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .padding(.vertical, 4).frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("languagePicker")
                        Text("Difficulty")
                            .font(.subheadline.weight(.semibold))
                        Picker("Level", selection: $draftDeckID) {
                            ForEach(decks.filter { $0.language == selected.language }) { Text("Level \($0.level)").tag($0.id) }
                        }
                        .pickerStyle(.menu)
                        .padding(.vertical, 4).frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("levelPicker")
                        Divider().padding(.vertical, 3)
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Active: \(savedDeck?.title ?? "None")", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(accent)
                                .accessibilityIdentifier("activeDeck")
                            Text(hasChanges ? "Save to use this deck for future wallpapers." : "Selection saved.")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Save selection") { deckID = selected.id }
                                    .buttonStyle(.bordered)
                                    .accessibilityIdentifier("saveDeck")
                                    .disabled(!hasChanges)
                                if hasChanges {
                                    Button("Cancel") { draftDeckID = savedDeck?.id ?? deckID }
                                        .buttonStyle(.bordered)
                                }
                            }
                        }
                        }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                        Button {
                            if dailySetupConfirmed && shortcutHasCompleted { runWallpaperShortcut() }
                            else { setupOpen = true }
                        } label: {
                            Label(dailySetupConfirmed ? "Apply wallpaper now" : "Enable automatic updates", systemImage: "lock.iphone")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .buttonBorderShape(.roundedRectangle(radius: 14))
                        .disabled(hasChanges)
                        .accessibilityIdentifier("applyWallpaperNow")
                        HStack(alignment: .firstTextBaseline) {
                            Text("Lock screen preview").font(.headline)
                            Spacer()
                            Text(date, format: .dateTime.month(.abbreviated).day())
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Button { previewOpen = true } label: {
                            Image(uiImage: Wallpaper.render(selected, date: date, cards: selected.previewCards(on: date)))
                                .resizable().scaledToFit().frame(maxHeight: 460)
                                .clipShape(RoundedRectangle(cornerRadius: 26))
                                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.10), lineWidth: 1))
                                .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
                                .padding(14)
                                .frame(maxWidth: .infinity)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Today's wallpaper preview")
                        .accessibilityIdentifier("wallpaperPreview")
                        .fullScreenCover(isPresented: $previewOpen) {
                            MockLockScreen(image: Wallpaper.render(selected, date: date, cards: selected.previewCards(on: date)))
                        }
                    } else { Text(error ?? "No decks available.") }
                }.padding(20)
            }.background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("LockLex").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $setupOpen) {
                ShortcutSetupView(
                    shortcutTested: shortcutHasCompleted,
                    onOpen: { openShortcuts() },
                    onInstall: { if let url = WallpaperShortcut.installURL { openExternal(url) } },
                    onInstallAutomation: { if let url = WallpaperShortcut.automationInstallURL { openExternal(url) } },
                    onRun: {
                        setupOpen = false
                        runWallpaperShortcut()
                    },
                    onConfirm: {
                        dailySetupConfirmed = true
                        setupOpen = false
                    }
                )
            }
            .alert("LockLex", isPresented: $showMessage) { Button("OK", role: .cancel) {} } message: { Text(message ?? "") }
        }.tint(accent).onOpenURL { handleShortcutCallback($0) }
        .task {
            do { decks = try Deck.bundled(); if !decks.contains(where: { $0.id == deckID }), let first = decks.first { deckID = first.id }; draftDeckID = deckID }
            catch { self.error = error.localizedDescription }
        }.onChange(of: scenePhase) { phase in if phase == .active { date = Date() } }
    }

    private func openShortcuts() {
        guard let url = URL(string: "shortcuts://") else { return }
        openExternal(url)
    }

    private func openExternal(_ url: URL) {
        openURL(url) { accepted in
            if !accepted {
                message = "Shortcuts is unavailable here. Open it on your iPhone."
                showMessage = true
            }
        }
    }

    private func runWallpaperShortcut() {
        guard !hasChanges else { return }
        let token = UUID().uuidString
        shortcutPendingToken = token
        openURL(WallpaperShortcut.runURL(token: token)) { accepted in
            if !accepted && shortcutPendingToken == token {
                shortcutPendingToken = ""
                message = "Could not open Shortcuts. Check that it is installed."
                showMessage = true
                setupOpen = true
            }
        }
    }

    private func handleShortcutCallback(_ url: URL) {
        guard let outcome = WallpaperShortcut.outcome(from: url, pendingToken: shortcutPendingToken) else { return }
        shortcutPendingToken = ""
        switch outcome {
        case .success:
            shortcutHasCompleted = true
            if !dailySetupConfirmed { setupOpen = true }
        case .cancelled:
            if !dailySetupConfirmed { setupOpen = true }
        case .failed(let reason):
            // A failed run does not mean that the daily automation was deleted.
            shortcutHasCompleted = false
            message = reason.map { "Shortcut failed: " + $0 } ?? "Could not apply wallpaper. Add the LockLex shortcut again."
            showMessage = true
        }
    }
}

private struct MockLockScreen: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        GeometryReader { g in
            let width = min(g.size.width, g.size.height * image.size.width / image.size.height)
            let height = width * image.size.height / image.size.width
            ZStack {
                Color.black.ignoresSafeArea()
                ZStack(alignment: .top) {
                    Image(uiImage: image).resizable().scaledToFit().frame(width: width, height: height)
                    VStack(spacing: 2) {
                        Text(Date(), format: .dateTime.weekday(.wide).month(.wide).day())
                            .font(.system(size: width * 0.045))
                        Text(Date(), style: .time).font(.system(size: width * 0.16, weight: .light, design: .rounded))
                    }.foregroundStyle(.white).padding(.top, height * 0.08)
                }.frame(width: width, height: height)
                VStack {
                    HStack {
                        Text("Simulated lock screen").font(.caption)
                        Spacer()
                        Button("Done") { dismiss() }.accessibilityIdentifier("closeFullScreenPreview")
                    }.padding().background(.black.opacity(0.8)).foregroundStyle(.white)
                    Spacer()
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.preferredColorScheme(.dark)
    }
}

private struct ShortcutSetupView: View {
    @Environment(\.dismiss) private var dismiss
    let shortcutTested: Bool
    let onOpen: () -> Void
    let onInstall: () -> Void
    let onInstallAutomation: () -> Void
    let onRun: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: shortcutTested ? "calendar.badge.clock" : "lock.iphone")
                        .font(.system(size: 44)).foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                    Text(shortcutTested ? "Schedule updates" : "Enable your lock screen")
                        .font(.largeTitle.bold())
                    Text(shortcutTested ? "Choose when Shortcuts should refresh your vocabulary. Each run selects two random cards." : "Install the ready-made shortcut and allow Apple to change your lock screen.")
                        .foregroundStyle(.secondary)
                    if !shortcutTested {
                        if WallpaperShortcut.installURL != nil {
                            Button("Add LockLex shortcut", action: onInstall)
                                .buttonStyle(.borderedProminent).controlSize(.large)
                            Text("Approve Add Shortcut in the Apple screen, then return here.")
                                .font(.subheadline)
                        } else {
                            Text("A ready-made shortcut is not available yet. Create it once:")
                                .font(.subheadline)
                            Text("Open Shortcuts → +. Name it LockLex. Add Get Daily Wallpaper from LockLex, then Set Wallpaper Photo. Use the first action's image, select only the Lock Screen and disable preview if offered.")
                                .font(.subheadline)
                            Button("Open Shortcuts", action: onOpen).buttonStyle(.borderedProminent)
                        }
                        Button("Apply wallpaper", action: onRun)
                            .buttonStyle(.bordered).controlSize(.large)
                            .accessibilityIdentifier("runWallpaperShortcut")
                        Text("Allow any Apple prompts. The next step schedules daily updates.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        if WallpaperShortcut.automationInstallURL != nil {
                            Button("Add daily automation", action: onInstallAutomation)
                                .buttonStyle(.borderedProminent).controlSize(.large)
                            Text("Approve the shared daily automation and return here.")
                                .font(.subheadline)
                        } else {
                            Text("In Shortcuts → Automation → + → Time of Day, choose a time and Run Immediately. Select LockLex. Add one daily trigger per desired hour.")
                                .font(.subheadline)
                            Button("Open Shortcuts", action: onOpen).buttonStyle(.borderedProminent)
                        }
                        Button("Done — updates enabled", action: onConfirm)
                            .buttonStyle(.borderedProminent).controlSize(.large)
                            .accessibilityIdentifier("finishDailySetup")
                    }
                    Text("You can skip for now. Changing language never requires a new shortcut.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(24)
            }
            .navigationTitle("Automatic updates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Not now") { dismiss() } } }
        }
    }
}
