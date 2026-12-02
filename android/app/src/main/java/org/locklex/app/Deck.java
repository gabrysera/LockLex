package org.locklex.app;

import android.content.Context;
import org.json.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.*;

final class Deck {
    record Card(String id, String front, String back, String reading) {}
    final String id, language, title;
    final int level;
    final List<Card> cards;
    Deck(JSONObject json) throws JSONException {
        if (json.getInt("schemaVersion") != 1) throw new JSONException("Unsupported deck schema");
        id = json.getString("id"); language = json.getString("language"); title = json.getString("title"); level = json.getInt("level");
        cards = new ArrayList<>(); JSONArray rows = json.getJSONArray("cards");
        for (int i = 0; i < rows.length(); i++) {
            JSONObject c = rows.getJSONObject(i);
            cards.add(new Card(c.getString("id"), c.getString("front"), c.getString("back"), c.optString("reading", "")));
        }
    }
    static final int CARDS_PER_WALLPAPER = 2;
    private String pairKey() { return "randomPair." + id; }
    List<Card> lastPair(Context context) {
        String stored = context.getSharedPreferences("locklex", 0).getString(pairKey(), "");
        List<Card> result = new ArrayList<>();
        for (String cardId : stored.split("\\n")) {
            for (Card card : cards) if (card.id().equals(cardId)) { result.add(card); break; }
        }
        return result.size() == Math.min(CARDS_PER_WALLPAPER, cards.size()) &&
            new HashSet<>(result).size() == result.size() ? result : Collections.emptyList();
    }
    List<Card> randomPair(List<Card> previous) {
        List<Card> shuffled = new ArrayList<>(cards);
        List<Card> result;
        do {
            Collections.shuffle(shuffled);
            result = new ArrayList<>(shuffled.subList(0, Math.min(CARDS_PER_WALLPAPER, cards.size())));
        } while (cards.size() > CARDS_PER_WALLPAPER && new HashSet<>(result).equals(new HashSet<>(previous)));
        return result;
    }
    void remember(Context context, List<Card> pair) {
        List<String> ids = new ArrayList<>();
        for (Card card : pair) ids.add(card.id());
        context.getSharedPreferences("locklex", 0).edit().putString(pairKey(), String.join("\n", ids)).apply();
    }
    List<Card> preview(Context context, LocalDate date) {
        List<Card> last = lastPair(context);
        return last.isEmpty() ? daily(date) : last;
    }
    List<Card> daily(LocalDate date) {
        List<Card> result = new ArrayList<>();
        if (cards.isEmpty()) return result;
        int batches = (cards.size() + 1) / CARDS_PER_WALLPAPER;
        int start = (int) Math.floorMod(date.toEpochDay(), (long)batches) * CARDS_PER_WALLPAPER;
        for (int i = 0; i < Math.min(CARDS_PER_WALLPAPER, cards.size()); i++) result.add(cards.get((start + i) % cards.size()));
        return result;
    }
    static List<Deck> all(Context context) throws Exception {
        String[] files = context.getAssets().list("");
        List<Deck> result = new ArrayList<>();
        if (files == null) return result;
        Arrays.sort(files);
        for (String file : files) if (file.endsWith(".json")) {
            try (InputStream stream = context.getAssets().open(file); ByteArrayOutputStream buffer = new ByteArrayOutputStream()) {
                byte[] bytes = new byte[4096]; int n;
                while ((n = stream.read(bytes)) != -1) buffer.write(bytes, 0, n);
                result.add(new Deck(new JSONObject(new String(buffer.toByteArray(), StandardCharsets.UTF_8))));
            }
        }
        return result;
    }
    static Deck selected(Context context) throws Exception {
        String id = context.getSharedPreferences("locklex", 0).getString("deckID", "ka-1");
        List<Deck> all = all(context);
        for (Deck d : all) if (d.id.equals(id)) return d;
        if (all.isEmpty()) throw new IllegalStateException("No bundled decks");
        return all.get(0);
    }
}
