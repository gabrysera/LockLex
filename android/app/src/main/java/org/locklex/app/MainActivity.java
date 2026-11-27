package org.locklex.app;

import android.app.Activity;
import android.os.Bundle;
import android.content.SharedPreferences;
import android.view.View;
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
    private TextView status;
    private Button enable, disable;
    private boolean busy;
    @Override public void onCreate(Bundle state) {
        super.onCreate(state); prefs = getSharedPreferences("locklex", 0);
        ScrollView scroll = new ScrollView(this); LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL); int padding = dp(24); body.setPadding(padding, padding, padding, padding); scroll.addView(body); setContentView(scroll);
        TextView title = new TextView(this); title.setText("LockLex"); title.setTextSize(30); body.addView(title);
        body.addView(label("Language")); language = new Spinner(this); body.addView(language);
        body.addView(label("Level")); level = new Spinner(this); body.addView(level);
        preview = new ImageView(this); preview.setScaleType(ImageView.ScaleType.FIT_CENTER); body.addView(preview, new LinearLayout.LayoutParams(-1, dp(420)));
        enable = new Button(this); enable.setText("Apply & enable daily rotation"); body.addView(enable);
        disable = new Button(this); disable.setText("Stop daily rotation"); body.addView(disable);
        status = label(prefs.getBoolean("enabled", false) ? "Daily rotation enabled." : "Daily rotation is off."); body.addView(status);
        try { decks = Deck.all(this); } catch (Exception e) { status.setText(e.toString()); enable.setEnabled(false); return; }
        if (decks.isEmpty()) { status.setText("No decks available."); enable.setEnabled(false); return; }
        List<String> languages = new ArrayList<>(); for (Deck d : decks) if (!languages.contains(d.language)) languages.add(d.language);
        language.setAdapter(adapter(languages));
        try { language.setSelection(languages.indexOf(Deck.selected(this).language)); } catch (Exception ignored) {}
        language.setOnItemSelectedListener(listener(() -> {
            String selected = (String) language.getSelectedItem(); levels = new ArrayList<>(); List<String> names = new ArrayList<>();
            for (Deck d : decks) if (d.language.equals(selected)) { levels.add(d); names.add("Level " + d.level); }
            level.setAdapter(adapter(names));
            for (int i = 0; i < levels.size(); i++) if (levels.get(i).id.equals(prefs.getString("deckID", "ka-1"))) level.setSelection(i);
        }));
        level.setOnItemSelectedListener(listener(() -> {
            int i = level.getSelectedItemPosition(); if (i < 0 || i >= levels.size()) return;
            Deck d = levels.get(i); prefs.edit().putString("deckID", d.id).apply(); preview.setImageBitmap(Wallpaper.render(this, d, LocalDate.now()));
        }));
        enable.setOnClickListener(v -> {
            busy = true; enable.setEnabled(false); disable.setEnabled(false); status.setText("Applying wallpaper…");
            executor.execute(() -> {
                try {
                    Wallpaper.apply(getApplicationContext(), Deck.selected(getApplicationContext()));
                    prefs.edit().putBoolean("enabled", true).apply(); DailyWorker.start(getApplicationContext());
                    runOnUiThread(() -> finished("Daily rotation enabled. Android may delay updates to save battery."));
                } catch (Exception e) { runOnUiThread(() -> finished("Could not apply wallpaper: " + e.getMessage())); }
            });
        });
        disable.setOnClickListener(v -> {
            if (busy) return;
            prefs.edit().putBoolean("enabled", false).apply(); DailyWorker.stop(this); status.setText("Daily rotation stopped. Existing wallpaper is unchanged.");
        });
    }
    @Override protected void onResume() {
        super.onResume();
        if (preview != null && !decks.isEmpty()) try { preview.setImageBitmap(Wallpaper.render(this, Deck.selected(this), LocalDate.now())); } catch (Exception ignored) {}
    }
    @Override protected void onDestroy() { executor.shutdown(); super.onDestroy(); }
    private void finished(String message) { busy = false; status.setText(message); enable.setEnabled(true); disable.setEnabled(true); }
    private int dp(int n) { return Math.round(n * getResources().getDisplayMetrics().density); }
    private TextView label(String text) { TextView v = new TextView(this); v.setText(text); v.setTextSize(16); return v; }
    private ArrayAdapter<String> adapter(List<String> items) { ArrayAdapter<String> a = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, items); a.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item); return a; }
    private android.widget.AdapterView.OnItemSelectedListener listener(Runnable task) {
        return new android.widget.AdapterView.OnItemSelectedListener() {
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) { task.run(); }
            public void onNothingSelected(AdapterView<?> parent) {}
        };
    }
}
