import SwiftUI
import UIKit

@main struct LockLexApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @AppStorage("deckID") private var deckID = "ka-1"
    @State private var decks: [Deck] = []
    @State private var error: String?
    @Environment(\.scenePhase) private var scenePhase
    @State private var date = Date()

    private var selected: Deck? { decks.first(where: { $0.id == deckID }) ?? decks.first }
    private var languages: [String] { Array(Set(decks.map(\.language))).sorted() }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let selected {
                        Picker("Language", selection: Binding(get: { selected.language }, set: { language in
                            if let first = decks.first(where: { $0.language == language }) { deckID = first.id }
                        })) {
                            ForEach(languages, id: \.self) { Text($0).tag($0) }
                        }
                        .accessibilityIdentifier("languagePicker")
                        Picker("Level", selection: $deckID) {
                            ForEach(decks.filter { $0.language == selected.language }) { Text("Level \($0.level)").tag($0.id) }
                        }
                        .accessibilityIdentifier("levelPicker")
                        Image(uiImage: Wallpaper.render(selected, date: date))
                            .resizable().scaledToFit().frame(maxHeight: 450)
                            .frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 16))
                            .accessibilityLabel("Today's wallpaper preview")
                            .accessibilityIdentifier("wallpaperPreview")
                        Text("Automatic lock screen setup").font(.headline)
                        Text("In Shortcuts, create a daily automation that runs immediately. Add LockLex's Get Daily Wallpaper action, then Set Wallpaper Photo. Choose your Lock Screen and disable preview if available.")
                            .font(.subheadline)
                        Text("One-time setup. No widget or account required.").font(.caption).foregroundStyle(.secondary)
                    } else { Text(error ?? "No decks available.") }
                }.padding()
            }.navigationTitle("LockLex")
        }.task {
            do { decks = try Deck.bundled(); if !decks.contains(where: { $0.id == deckID }), let first = decks.first { deckID = first.id } }
            catch { self.error = error.localizedDescription }
        }.onChange(of: scenePhase) { phase in if phase == .active { date = Date() } }
    }
}
