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
                        Text("Preview only — not installed on your lock screen. After saving a new deck, run your Shortcut manually to update today’s wallpaper; otherwise it updates at the next scheduled run.")
                            .font(.caption).foregroundStyle(.secondary)
                        Text("Automatic lock screen setup").font(.headline)
                        Text("Shortcuts (Comandi Rapidi in Italian) is Apple's free automation app. iOS requires one-time setup. If it is unavailable in your simulator, test on a real iPhone.")
                            .font(.subheadline)
                        Button("Open Shortcuts") {
                            if let url = URL(string: "shortcuts://") {
                                openURL(url) { accepted in
                                    if !accepted { message = "Shortcuts is unavailable here. Open it on your iPhone."; showMessage = true }
                                }
                            }
                        }.buttonStyle(.borderedProminent)
                        Text("1. In Settings → Wallpaper, create a Photos lock screen if needed.\n2. In Shortcuts → Automation → + → Time of Day, choose Daily and Run Immediately.\n3. Add Get Daily Wallpaper from LockLex, then Set Wallpaper Photo. Pass the generated image to the wallpaper action and select your lock screen. Disable preview if offered.\n4. Run once manually and grant permissions. Lock the phone to check. Disable the automation to stop updates.")
                            .font(.subheadline)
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
            .alert("LockLex", isPresented: $showMessage) { Button("OK", role: .cancel) {} } message: { Text(message ?? "") }
        }.task {
            do { decks = try Deck.bundled(); if !decks.contains(where: { $0.id == deckID }), let first = decks.first { deckID = first.id }; draftDeckID = deckID }
            catch { self.error = error.localizedDescription }
        }.onChange(of: scenePhase) { phase in if phase == .active { date = Date() } }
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
