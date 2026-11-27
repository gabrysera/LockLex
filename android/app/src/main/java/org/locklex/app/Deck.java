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
    List<Card> daily(LocalDate date) {
        List<Card> result = new ArrayList<>();
        if (cards.isEmpty()) return result;
        int batches = (cards.size() + 9) / 10;
        int start = (int) Math.floorMod(date.toEpochDay(), (long)batches) * 10;
        for (int i = 0; i < Math.min(10, cards.size()); i++) result.add(cards.get((start + i) % cards.size()));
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
