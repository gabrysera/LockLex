import SwiftUI
import UIKit

@main struct LockLexApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

private let lexAccent = Color(red: 0.12, green: 0.40, blue: 0.34)

struct ContentView: View {
    @AppStorage("deckID") private var deckID = "ka-1"
    @AppStorage("photoSetupAlbumID") private var setupAlbumID = ""
    @State private var draftDeckID = "ka-1"
    @State private var decks: [Deck] = []
    @State private var sample: [Card] = []
    @State private var busy = false
    @State private var previewOpen = false
    @State private var setupOpen = false
    @State private var currentAlbumID = ""
    @State private var error: String?
    @State private var showError = false
    @Environment(\.colorScheme) private var colorScheme
    private var accent: Color { colorScheme == .dark ? Color(red: 0.58, green: 0.79, blue: 0.71) : lexAccent }
    private var selected: Deck? { decks.first { $0.id == draftDeckID } ?? decks.first }
    private var savedDeck: Deck? { decks.first { $0.id == deckID } }
    private var languages: [String] { Array(Set(decks.map(\.language))).sorted() }

    @MainActor private func publisher() -> any AlbumPublishing {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-LockLexAlbumUITest") { return TestPhotoAlbum() }
        #endif
        return PhotoAlbum()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let selected {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("A LITTLE EVERY DAY").font(.caption.weight(.semibold)).tracking(2).foregroundStyle(accent)
                            Text("Words to live with.").font(.system(.title, design: .serif).weight(.semibold))
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Language").font(.subheadline.weight(.semibold))
                            Picker("Language", selection: Binding(get: { selected.language }, set: { language in
                                if let first = decks.first(where: { $0.language == language }) { draftDeckID = first.id }
                            })) {
                                ForEach(languages, id: \.self) { Text($0).tag($0) }
                            }.pickerStyle(.menu).accessibilityIdentifier("languagePicker")
                            Text("Difficulty").font(.subheadline.weight(.semibold))
                            Picker("Level", selection: $draftDeckID) {
                                ForEach(decks.filter { $0.language == selected.language }) { Text("Level \($0.level)").tag($0.id) }
                            }.pickerStyle(.menu).accessibilityIdentifier("levelPicker")
                            if let savedDeck, !setupAlbumID.isEmpty {
                                Label("In your album: \(savedDeck.title)", systemImage: "checkmark.circle.fill")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(accent)
                                    .accessibilityIdentifier("activeDeck")
                                Button("Photo Shuffle setup and help") {
                                    currentAlbumID = setupAlbumID
                                    setupOpen = true
                                }
                            }
                            Button {
                                Task { await save(selected) }
                            } label: {
                                HStack {
                                    if busy { ProgressView().tint(.white) }
                                    Text(busy ? "Preparing wallpapers…" : "Save selection")
                                }.frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent).controlSize(.large)
                            .disabled(busy).accessibilityIdentifier("saveDeck")
                        }
                        .disabled(busy)
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))

                        Text("Lock screen preview").font(.headline)
                        Button { previewOpen = true } label: {
                            Image(uiImage: Wallpaper.render(selected, cards: previewPair(selected)))
                                .resizable().scaledToFit().frame(maxHeight: 460)
                                .clipShape(RoundedRectangle(cornerRadius: 26))
                                .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
                                .padding(14).frame(maxWidth: .infinity)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                        }.buttonStyle(.plain)
                        .accessibilityLabel("Wallpaper preview").accessibilityIdentifier("wallpaperPreview")
                        .fullScreenCover(isPresented: $previewOpen) {
                            MockLockScreen(image: Wallpaper.render(selected, cards: previewPair(selected)))
                        }
                    } else { Text(error ?? "No decks available.") }
                }.padding(20)
            }.background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("LockLex").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $setupOpen) {
                AlbumSetupView {
                    setupAlbumID = currentAlbumID
                    setupOpen = false
                }
                .interactiveDismissDisabled()
            }
            .alert("LockLex", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }.tint(accent)
        .task {
            do {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-LockLexResetAlbumUITest") {
                    deckID = "ka-1"
                    setupAlbumID = ""
                }
                #endif
                decks = try Deck.bundled()
                if !decks.contains(where: { $0.id == deckID }), let first = decks.first { deckID = first.id }
                draftDeckID = deckID
                refreshSample()
            } catch { self.error = error.localizedDescription }
        }
        .onChange(of: draftDeckID) { _ in refreshSample() }
    }

    private func refreshSample() { sample = selected?.wallpaperPairs().first ?? [] }
    private func previewPair(_ deck: Deck) -> [Card] {
        sample.isEmpty || !sample.allSatisfy { deck.cards.contains($0) } ? Array(deck.cards.prefix(2)) : sample
    }

    @MainActor private func save(_ deck: Deck) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            currentAlbumID = try await publisher().publish(deck)
            deckID = deck.id
            if setupAlbumID != currentAlbumID { setupOpen = true }
        } catch {
            self.error = error.localizedDescription
            showError = true
        }
    }
}

private struct AlbumSetupView: View {
    let onDone: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "photo.on.rectangle.angled").font(.system(size: 48)).foregroundStyle(.tint)
                Text("Your album is ready").font(.largeTitle.bold())
                Text("If your lock screen still shows a previous deck, select the LockLex album again in Wallpaper settings.")
                    .foregroundStyle(.secondary)
                Text("1. Open Settings → Wallpaper → Add New Wallpaper.\n\n2. Choose Photo Shuffle, then Album → LockLex.\n\n3. Set Shuffle Frequency to On Lock and tap Use Album.\n\n4. Tap Add, then Customize Home Screen if you want to keep a different home wallpaper.")
                    .font(.body)
                Button("Done", action: onDone).buttonStyle(.borderedProminent).controlSize(.large)
                    .accessibilityIdentifier("finishAlbumSetup")
            }.padding(24)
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

