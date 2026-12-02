package org.locklex.app;

import android.app.Activity;
import android.os.Bundle;
import android.content.SharedPreferences;
import android.view.View;
import android.util.Log;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.content.res.ColorStateList;
import android.widget.*;
import java.time.LocalDate;
import java.util.*;
import java.util.concurrent.Executors;
import java.util.concurrent.ExecutorService;

public final class MainActivity extends Activity {
    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private SharedPreferences prefs;
    private List<Deck> decks = new ArrayList<>(), levels = new ArrayList<>();
    private Spinner language, level;
    private ImageView preview;
    private TextView status, activeDeck;
    private Button save;
    private Deck draft;
    private String renderedDeckId;
    private List<Deck.Card> renderedCards;
    private Button enable, disable;
    private boolean busy;
    private static final int INK = Color.rgb(26, 42, 40), ACCENT = Color.rgb(31, 102, 86), PAPER = Color.rgb(244, 246, 242);
    @Override public void onCreate(Bundle state) {
        super.onCreate(state); prefs = getSharedPreferences("locklex", 0);
        if (prefs.getBoolean("enabled", false) && !prefs.getBoolean("hourlyScheduleMigrated", false)) {
            DailyWorker.start(getApplicationContext());
            prefs.edit().putBoolean("hourlyScheduleMigrated", true).apply();
        }
        ScrollView scroll = new ScrollView(this); LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL); int padding = dp(20); body.setPadding(padding, padding, padding, padding); body.setBackgroundColor(PAPER); scroll.setBackgroundColor(PAPER); scroll.addView(body); setContentView(scroll);
        TextView brand = label("LOCKLEX  /  A LITTLE EVERY DAY");
        brand.setTextSize(12); brand.setLetterSpacing(.10f); brand.setTextColor(ACCENT);
        add(body, brand, 0);
        TextView title = label("Words to live with.");
        title.setTextSize(29); title.setTypeface(Typeface.create("serif", Typeface.NORMAL));
        add(body, title, 5);
        TextView subtitle = label("Vocabulary at a glance.");
        subtitle.setTextSize(14); add(body, subtitle, 4);

        LinearLayout selection = new LinearLayout(this);
        selection.setOrientation(LinearLayout.VERTICAL);
        selection.setPadding(dp(14), dp(12), dp(14), dp(12));
        selection.setBackground(rounded(Color.WHITE, 18));
        add(body, selection, 16);
        selection.addView(label("Language")); language = new Spinner(this); selection.addView(language);
        selection.addView(label("Level")); level = new Spinner(this); selection.addView(level);
        activeDeck = label(""); activeDeck.setTextColor(ACCENT); activeDeck.setTextSize(14); add(selection, activeDeck, 8);
        save = new Button(this); save.setText("Save selection"); save.setEnabled(false);
        styleButton(save, false); add(selection, save, 4);

        enable = new Button(this); enable.setText("Apply & enable hourly rotation"); enable.setEnabled(false);
        styleButton(enable, true); add(body, enable, 10);
        status = label(prefs.getBoolean("enabled", false) ? "Hourly rotation enabled." : "Hourly rotation is off.");
        status.setTextSize(14); add(body, status, 4);

        TextView heading = label("Today's lock screen");
        heading.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL)); add(body, heading, 18);
        preview = new ImageView(this); preview.setScaleType(ImageView.ScaleType.FIT_CENTER);
        preview.setPadding(dp(12), dp(12), dp(12), dp(12)); preview.setBackground(rounded(Color.WHITE, 20));
        preview.setContentDescription("Today's wallpaper preview");
        LinearLayout.LayoutParams previewParams = new LinearLayout.LayoutParams(-1, dp(440));
        previewParams.topMargin = dp(8); body.addView(preview, previewParams);
        disable = new Button(this); disable.setText("Stop hourly rotation");
        styleButton(disable, false); add(body, disable, 10);
        try { decks = Deck.all(this); } catch (Exception e) { status.setText(e.toString()); enable.setEnabled(false); return; }
        if (decks.isEmpty()) { status.setText("No decks available."); enable.setEnabled(false); return; }
        List<String> languages = new ArrayList<>(); for (Deck d : decks) if (!languages.contains(d.language)) languages.add(d.language);
        language.setAdapter(adapter(languages));
        try { language.setSelection(languages.indexOf(Deck.selected(this).language)); } catch (Exception ignored) {}
        language.setOnItemSelectedListener(listener(() -> {
            String selected = (String) language.getSelectedItem(); levels = new ArrayList<>(); List<String> names = new ArrayList<>();
            for (Deck d : decks) if (d.language.equals(selected)) { levels.add(d); names.add("Level " + d.level); }
            level.setAdapter(adapter(names));
            int chosen = 0;
            for (int i = 0; i < levels.size(); i++) if (levels.get(i).id.equals(prefs.getString("deckID", "ka-1"))) chosen = i;
            if (!levels.isEmpty()) {
                level.setSelection(chosen);
                updateDraft(levels.get(chosen));
            }
        }));
        level.setOnItemSelectedListener(listener(() -> {
            int i = level.getSelectedItemPosition(); if (i < 0 || i >= levels.size()) return;
            Deck d = levels.get(i);
            if (d.language.equals(language.getSelectedItem())) updateDraft(d);
        }));
        save.setOnClickListener(v -> {
            if (draft == null || busy) return;
            if (!prefs.edit().putString("deckID", draft.id).commit()) { status.setText("Could not save selection."); return; }
            refreshSelectionStatus();
            status.setText("Selection saved. Apply now or wait for the next scheduled update if enabled.");
        });
        enable.setOnClickListener(v -> {
            if (busy || draft == null || !draft.id.equals(prefs.getString("deckID", "ka-1"))) return;
            busy = true; enable.setEnabled(false); disable.setEnabled(false); save.setEnabled(false); language.setEnabled(false); level.setEnabled(false); status.setText("Applying wallpaper…");
            executor.execute(() -> {
                try {
                    Wallpaper.apply(getApplicationContext(), Deck.selected(getApplicationContext()));
                    prefs.edit().putBoolean("enabled", true).apply(); DailyWorker.start(getApplicationContext());
                    runOnUiThread(() -> finished("Hourly rotation enabled. Android may delay updates to save battery."));
                } catch (Exception e) {
                    Log.e("LockLex", "Wallpaper application failed", e);
                    runOnUiThread(() -> finished("Could not apply wallpaper: " + e));
                }
            });
        });
        disable.setOnClickListener(v -> {
            if (busy) return;
            prefs.edit().putBoolean("enabled", false).apply(); DailyWorker.stop(this); status.setText("Hourly rotation stopped. Existing wallpaper is unchanged.");
        });
    }
    @Override protected void onResume() {
        super.onResume();
        if (preview != null && draft != null) updateDraft(draft);
    }
    @Override protected void onDestroy() { executor.shutdown(); super.onDestroy(); }
    private void finished(String message) { busy = false; status.setText(message); language.setEnabled(true); level.setEnabled(true); disable.setEnabled(true); if (draft != null) updateDraft(draft); else refreshSelectionStatus(); }
    private void updateDraft(Deck deck) {
        draft = deck;
        LocalDate today = LocalDate.now();
        List<Deck.Card> pair = deck.preview(this, today);
        if (!deck.id.equals(renderedDeckId) || !pair.equals(renderedCards)) {
            preview.setImageBitmap(Wallpaper.render(this, deck, pair));
            renderedDeckId = deck.id;
            renderedCards = pair;
        }
        refreshSelectionStatus();
    }
    private void refreshSelectionStatus() {
        String id = prefs.getString("deckID", "ka-1");
        String title = id;
        for (Deck d : decks) if (d.id.equals(id)) title = d.title;
        boolean dirty = draft != null && !draft.id.equals(id);
        activeDeck.setText("Active: " + title + (dirty ? "\nUnsaved selection — save before applying." : "\nSelection saved."));
        save.setEnabled(dirty && !busy);
        enable.setEnabled(draft != null && !dirty && !busy);
    }
    private int dp(int n) { return Math.round(n * getResources().getDisplayMetrics().density); }
    private TextView label(String text) {
        TextView v = new TextView(this); v.setText(text); v.setTextSize(16); v.setTextColor(INK); return v;
    }
    private GradientDrawable rounded(int color, int radius) {
        GradientDrawable bg = new GradientDrawable(); bg.setColor(color); bg.setCornerRadius(dp(radius)); return bg;
    }
    private void add(LinearLayout parent, View child, int top) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(-1, -2);
        p.topMargin = dp(top); parent.addView(child, p);
    }
    private void styleButton(Button button, boolean primary) {
        button.setAllCaps(false); button.setTextSize(15);
        button.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL));
        button.setMinHeight(dp(48));
        int[][] states = new int[][] {new int[] {-android.R.attr.state_enabled}, new int[] {}};
        button.setBackgroundTintList(new ColorStateList(states,
            new int[] {Color.rgb(219, 226, 221), primary ? ACCENT : Color.rgb(226, 237, 231)}));
        button.setTextColor(new ColorStateList(states,
            new int[] {Color.rgb(96, 110, 105), primary ? Color.WHITE : INK}));
    }
    private ArrayAdapter<String> adapter(List<String> items) { ArrayAdapter<String> a = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, items); a.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item); return a; }
    private android.widget.AdapterView.OnItemSelectedListener listener(Runnable task) {
        return new android.widget.AdapterView.OnItemSelectedListener() {
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) { task.run(); }
            public void onNothingSelected(AdapterView<?> parent) {}
        };
    }
}
