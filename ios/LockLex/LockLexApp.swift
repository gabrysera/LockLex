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
                        Text("Choose your daily vocabulary").font(.headline)
                        Picker("Language", selection: Binding(get: { selected.language }, set: { language in
                            if let first = decks.first(where: { $0.language == language }) { draftDeckID = first.id }
                        })) {
                            ForEach(languages, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("languagePicker")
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
                            Text(hasChanges ? "Unsaved selection — daily updates still use the active deck." : "Selection saved for daily updates.")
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
                            if shortcutHasCompleted { runWallpaperShortcut() }
                            else { setupOpen = true }
                        } label: {
                            Label("Apply wallpaper now", systemImage: "lock.iphone")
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
                        Text("Preview only — not installed on your lock screen. After saving a new deck, tap Apply wallpaper now or wait for the next scheduled run.")
                            .font(.caption).foregroundStyle(.secondary)
                        Text("Automatic lock screen setup").font(.headline)
                        Text("One-time setup with Apple's Shortcuts app. Daily updates use the saved language and level.")
                            .font(.subheadline)
                        Button("Set up automatic updates") { setupOpen = true }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("shortcutSetup")
                        Button("Open Shortcuts") { openShortcuts() }
                            .buttonStyle(.bordered)
                        Text("Set it manually").font(.headline)
                        Button("Save wallpaper to Photos") {
                            let image = Wallpaper.render(savedDeck ?? selected, date: date)
                            Task { await saveWallpaper(image) }
                        }.buttonStyle(.bordered).disabled(hasChanges)
                        Text("Save your language selection first. After saving the image, use Settings → Wallpaper → Add New Wallpaper → Photos. Customize Home Screen separately to preserve it. This does not enable daily rotation.")
                            .font(.caption).foregroundStyle(.secondary)
                        .fullScreenCover(isPresented: $previewOpen) {
                            MockLockScreen(image: Wallpaper.render(selected, date: date))
                        }
                    } else { Text(error ?? "No decks available.") }
                }.padding()
            }.navigationTitle("LockLex")
            .sheet(isPresented: $setupOpen) {
                ShortcutSetupView(
                    onOpen: { openShortcuts() },
                    onInstall: { if let url = WallpaperShortcut.installURL { openURL(url) } },
                    onRun: { setupOpen = false; runWallpaperShortcut() }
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
            shortcutStatus = "Shortcut finished. Check your lock screen to confirm the wallpaper."
        case .cancelled:
            shortcutStatus = "Wallpaper shortcut cancelled."
        case .failed(let reason):
            shortcutHasCompleted = false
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
    let onOpen: () -> Void
    let onInstall: () -> Void
    let onRun: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Set up once, then use Apply wallpaper now or let iOS run the shortcut each day.")
                        .font(.subheadline)
                    Text("1. Create or install LockLex").font(.headline)
                    if WallpaperShortcut.installURL != nil {
                        Button("Add LockLex shortcut", action: onInstall)
                            .buttonStyle(.borderedProminent)
                    } else {
                        Text("In Shortcuts, tap +, name the shortcut exactly LockLex, add Get Daily Wallpaper from LockLex, then add Set Wallpaper Photo. Use the generated image as its input. Choose your Lock Screen, not your Home Screen. Turn off preview if available. Save the shortcut.")
                            .font(.subheadline)
                    }
                    Button("Open Shortcuts", action: onOpen).buttonStyle(.bordered)
                    Text("2. Test the shortcut").font(.headline)
                    Text("Run it once and grant any permissions iOS requests. The app will receive a completion or error response. Check the actual lock screen.")
                        .font(.subheadline)
                    Button("Run LockLex shortcut", action: onRun)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("runWallpaperShortcut")
                    Text("3. Schedule daily updates").font(.headline)
                    Text("In Shortcuts → Automation → + → Time of Day, choose a time, Daily, and Run Immediately. Select the LockLex shortcut (or use Run Shortcut and choose LockLex). Save. To stop updates, disable the automation.")
                        .font(.subheadline)
                    Text("No new shortcut is needed when you change language. Appetize may not provide Shortcuts or wallpaper actions.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(20)
            }
            .navigationTitle("Wallpaper setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
