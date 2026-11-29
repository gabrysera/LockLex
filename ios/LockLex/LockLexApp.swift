import SwiftUI
import UIKit
import Photos

@main struct LockLexApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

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
    @State private var shortcutStatus = ""
    @AppStorage("dailySetupConfirmed") private var dailySetupConfirmed = false
    @State private var continueSetupAfterRun = false
    @State private var showHelp = false
    @Environment(\.openURL) private var openURL

    private var selected: Deck? { decks.first(where: { $0.id == draftDeckID }) ?? savedDeck }
    private var savedDeck: Deck? { decks.first(where: { $0.id == deckID }) ?? decks.first }
    private var hasChanges: Bool { selected?.id != savedDeck?.id }
    private var languages: [String] { Array(Set(decks.map(\.language))).sorted() }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let selected {
                        Text(dailySetupConfirmed ? "Your daily vocabulary" : "Learn a little every day")
                            .font(.title2.bold())
                        if !dailySetupConfirmed {
                            Text("Choose a language, a level and enable daily wallpapers.")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Text(dailySetupConfirmed ? "Language" : "1. Choose your language")
                            .font(.subheadline.weight(.semibold))
                        Picker("Language", selection: Binding(get: { selected.language }, set: { language in
                            if let first = decks.first(where: { $0.language == language }) { draftDeckID = first.id }
                        })) {
                            ForEach(languages, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("languagePicker")
                        Text(dailySetupConfirmed ? "Difficulty" : "2. Choose your difficulty")
                            .font(.subheadline.weight(.semibold))
                        Picker("Level", selection: $draftDeckID) {
                            ForEach(decks.filter { $0.language == selected.language }) { Text("Level \($0.level)").tag($0.id) }
                        }
                        .pickerStyle(.menu)
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("levelPicker")
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Active: \(savedDeck?.title ?? "None")", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                .accessibilityIdentifier("activeDeck")
                            Text(hasChanges ? "Save to use this deck for future wallpapers." : "Selection saved.")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Save selection") { deckID = selected.id }
                                    .buttonStyle(.borderedProminent)
                                    .accessibilityIdentifier("saveDeck")
                                    .disabled(!hasChanges)
                                if hasChanges {
                                    Button("Cancel") { draftDeckID = savedDeck?.id ?? deckID }
                                        .buttonStyle(.bordered)
                                }
                            }
                        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        Button {
                            if dailySetupConfirmed && shortcutHasCompleted { runWallpaperShortcut() }
                            else { setupOpen = true }
                        } label: {
                            Label(dailySetupConfirmed ? "Apply wallpaper now" : "3. Enable automatic updates", systemImage: "lock.iphone")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .disabled(hasChanges)
                        .accessibilityIdentifier("applyWallpaperNow")
                        if !shortcutStatus.isEmpty {
                            Text(shortcutStatus).font(.caption).foregroundStyle(.secondary)
                        }
                        Button { previewOpen = true } label: {
                            Image(uiImage: Wallpaper.render(selected, date: date))
                                .resizable().scaledToFit().frame(maxHeight: 500)
                                .frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Today's wallpaper preview")
                        .accessibilityIdentifier("wallpaperPreview")
                        Button("Full-screen preview") { previewOpen = true }
                            .buttonStyle(.bordered)
                        Text("Preview only. Save your selection to use it for future updates.")
                            .font(.caption).foregroundStyle(.secondary)
                        DisclosureGroup("Wallpaper settings & help", isExpanded: $showHelp) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(dailySetupConfirmed ? "Daily setup confirmed by you. iOS controls the schedule." : "Daily updates have not been confirmed yet.")
                                    .font(.caption).foregroundStyle(.secondary)
                                Button("Manage automatic updates") { setupOpen = true }
                                    .accessibilityIdentifier("shortcutSetup")
                                Button("Open Shortcuts") { openShortcuts() }
                                Button("Save wallpaper to Photos") {
                                    let image = Wallpaper.render(savedDeck ?? selected, date: date)
                                    Task { await saveWallpaper(image) }
                                }.disabled(hasChanges)
                                Text("To stop updates, disable the automation in Shortcuts, then reset setup here. Exporting a photo does not enable daily updates.")
                                    .font(.caption).foregroundStyle(.secondary)
                                Button("Reset setup status", role: .destructive) {
                                    dailySetupConfirmed = false
                                    shortcutHasCompleted = false
                                    shortcutPendingToken = ""
                                    continueSetupAfterRun = false
                                    shortcutStatus = "Setup reset. Existing iOS automations are not deleted."
                                }
                            }.buttonStyle(.bordered).padding(.top, 8)
                        }.accessibilityIdentifier("wallpaperHelp")
                        .fullScreenCover(isPresented: $previewOpen) {
                            MockLockScreen(image: Wallpaper.render(selected, date: date))
                        }
                    } else { Text(error ?? "No decks available.") }
                }.padding()
            }.navigationTitle("LockLex")
            .sheet(isPresented: $setupOpen) {
                ShortcutSetupView(
                    shortcutTested: shortcutHasCompleted,
                    onOpen: { openShortcuts() },
                    onInstall: { if let url = WallpaperShortcut.installURL { openExternal(url) } },
                    onInstallAutomation: { if let url = WallpaperShortcut.automationInstallURL { openExternal(url) } },
                    onRun: {
                        continueSetupAfterRun = true
                        setupOpen = false
                        runWallpaperShortcut()
                    },
                    onConfirm: {
                        dailySetupConfirmed = true
                        setupOpen = false
                        shortcutStatus = "Daily setup confirmed. iOS manages the schedule."
                    }
                )
            }
            .alert("LockLex", isPresented: $showMessage) { Button("OK", role: .cancel) {} } message: { Text(message ?? "") }
        }.onOpenURL { handleShortcutCallback($0) }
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
        shortcutStatus = "Opening the LockLex shortcut…"
        openURL(WallpaperShortcut.runURL(token: token)) { accepted in
            if !accepted && shortcutPendingToken == token {
                shortcutPendingToken = ""
                continueSetupAfterRun = false
                shortcutStatus = "Shortcuts could not be opened. Check setup on a real iPhone."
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
            shortcutStatus = "Wallpaper shortcut finished. Check your lock screen."
            if continueSetupAfterRun && !dailySetupConfirmed { setupOpen = true }
            continueSetupAfterRun = false
        case .cancelled:
            continueSetupAfterRun = false
            shortcutStatus = "Wallpaper shortcut cancelled."
        case .failed(let reason):
            shortcutHasCompleted = false
            dailySetupConfirmed = false
            continueSetupAfterRun = false
            shortcutStatus = reason.map { "Shortcut failed: " + $0 } ?? "Shortcut failed. Check the setup."
            setupOpen = true
        }
    }

    @MainActor private func saveWallpaper(_ image: UIImage) async {
        defer { showMessage = true }
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            message = "Allow LockLex to add photos in Settings."
            return
        }
        guard let png = image.pngData() else { message = "Could not generate wallpaper."; return }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
            }
            message = "Saved. Choose the image in Settings → Wallpaper."
        } catch { message = error.localizedDescription }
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
                        Text(Date(), style: .time).font(.system(size: width * 0.16, weight: .semibold))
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
    @State private var confirmed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: shortcutTested ? "calendar.badge.clock" : "lock.iphone")
                        .font(.system(size: 44)).foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                    Text(shortcutTested ? "Make it daily" : "Enable your lock screen")
                        .font(.largeTitle.bold())
                    Text(shortcutTested ? "One final approval, then your saved vocabulary can refresh every day." : "Apple needs your permission once to change your wallpaper.")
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
                        Button("Test wallpaper", action: onRun)
                            .buttonStyle(.bordered).controlSize(.large)
                            .accessibilityIdentifier("runWallpaperShortcut")
                        Text("Approve any Apple prompts and check your lock screen. Testing the shortcut does not schedule daily updates.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        if WallpaperShortcut.automationInstallURL != nil {
                            Button("Add daily automation", action: onInstallAutomation)
                                .buttonStyle(.borderedProminent).controlSize(.large)
                            Text("Approve the shared daily automation and return here.")
                                .font(.subheadline)
                        } else {
                            Text("In Shortcuts → Automation → + → Time of Day, choose a daily time and Run Immediately. Select LockLex (or Run Shortcut → LockLex). Save.")
                                .font(.subheadline)
                            Button("Open Shortcuts", action: onOpen).buttonStyle(.borderedProminent)
                        }
                        Toggle("I checked my lock screen and enabled the daily automation", isOn: $confirmed)
                            .accessibilityIdentifier("confirmDailySetup")
                        Button("Finish setup", action: onConfirm)
                            .buttonStyle(.borderedProminent).controlSize(.large)
                            .disabled(!confirmed)
                            .accessibilityIdentifier("finishDailySetup")
                        Button("Test wallpaper again", action: onRun).buttonStyle(.bordered)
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
