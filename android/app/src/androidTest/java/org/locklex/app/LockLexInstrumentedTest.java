package org.locklex.app;

import android.app.WallpaperManager;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.drawable.Drawable;
import android.os.SystemClock;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.Spinner;
import android.widget.TextView;
import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;
import androidx.work.WorkInfo;
import androidx.work.WorkManager;
import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import java.io.File;
import java.io.FileOutputStream;
import java.time.LocalDate;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.function.Predicate;
import java.util.stream.Collectors;
import static org.junit.Assert.*;

@RunWith(AndroidJUnit4.class)
public class LockLexInstrumentedTest {
    private Context context;
    private static final LocalDate DATE = LocalDate.of(2026, 1, 1);

    @Before public void reset() throws Exception {
        context = ApplicationProvider.getApplicationContext();
        WorkManager.getInstance(context).cancelUniqueWork(DailyWorker.NAME)
            .getResult().get(15, TimeUnit.SECONDS);
        assertTrue(context.getSharedPreferences("locklex", 0).edit().clear().commit());
    }

    @After public void cleanup() throws Exception {
        if (context == null) return;
        context.getSharedPreferences("locklex", 0).edit().clear().commit();
        WorkManager.getInstance(context).cancelUniqueWork(DailyWorker.NAME)
            .getResult().get(15, TimeUnit.SECONDS);
    }

    private static Set<String> ids(List<Deck.Card> cards) {
        return cards.stream().map(Deck.Card::id).collect(Collectors.toSet());
    }

    @Test public void bundledDeckAndThirtyDayRotation() throws Exception {
        Deck deck = Deck.selected(context);
        assertEquals("ka-1", deck.id);
        assertEquals(30, deck.cards.size());
        for (Deck.Card card : deck.cards) {
            assertFalse(card.front().isEmpty());
            assertFalse(card.back().isEmpty());
            assertFalse(card.reading().isEmpty());
        }
        for (int day = 0; day < 30; day++) {
            LocalDate date = DATE.plusDays(day);
            List<Deck.Card> today = deck.daily(date);
            assertEquals(2, today.size());
            assertEquals(2, ids(today).size());
            assertEquals(today, deck.daily(date));
            assertEquals(today, deck.daily(date.plusDays(15)));
            Set<String> cycle = new HashSet<>();
            for (int offset = 0; offset < 15; offset++) cycle.addAll(ids(deck.daily(date.plusDays(offset))));
            assertEquals(ids(deck.cards), cycle);
        }
        context.getSharedPreferences("locklex", 0).edit().putString("deckID", "unknown").commit();
        assertEquals(Deck.all(context).get(0).id, Deck.selected(context).id);
    }

    @Test public void turkishDeckSelectionAndRotation() throws Exception {
        for (int level = 1; level <= 2; level++) {
            String deckId = "tr-" + level;
            assertTrue(Deck.all(context).stream().anyMatch(d -> d.id.equals(deckId)));
            assertTrue(context.getSharedPreferences("locklex", 0).edit().putString("deckID", deckId).commit());
            Deck deck = Deck.selected(context);
            assertEquals(deckId, deck.id);
            assertEquals("Turkish", deck.language);
            assertEquals(level, deck.level);
            assertEquals(30, deck.cards.size());
            Set<String> cycle = new HashSet<>();
            for (int day = 0; day < 15; day++) {
                List<Deck.Card> cards = deck.daily(DATE.plusDays(day));
                assertEquals(2, cards.size());
                cycle.addAll(ids(cards));
                Bitmap image = Wallpaper.render(context, deck, DATE.plusDays(day));
                try {
                    assertEquals(1080, image.getWidth());
                    assertTrue(image.getHeight() >= 1944);
                    assertWallpaperLayout(image);
                } finally {
                    image.recycle();
                }
            }
            assertEquals(ids(deck.cards), cycle);
            assertEquals(deck.daily(DATE), deck.daily(DATE.plusDays(15)));
        }
    }

    @Test public void wallpaperIsNonblankAndChangesDaily() throws Exception {
        Deck deck = Deck.selected(context);
        Bitmap first = null;
        try {
            for (int day = 0; day < 3; day++) {
                Bitmap bitmap = Wallpaper.render(context, deck, DATE.plusDays(day));
                try {
                    assertEquals(1080, bitmap.getWidth());
                    assertTrue(bitmap.getHeight() >= 1944);
                    assertWallpaperLayout(bitmap);
                    int background = Color.rgb(14, 19, 26);
                    int ink = 0;
                    for (int y = 0; y < bitmap.getHeight(); y += 4)
                        for (int x = 0; x < bitmap.getWidth(); x += 4)
                            if (bitmap.getPixel(x, y) != background) ink++;
                    assertTrue("Wallpaper must contain visible text pixels", ink > 100);
                    if (first != null) assertFalse("Different days must render differently", first.sameAs(bitmap));
                    try (FileOutputStream stream = new FileOutputStream(new File(context.getFilesDir(), "wallpaper-day-" + day + ".png"))) {
                        assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream));
                    }
                    if (first == null) first = bitmap;
                } finally {
                    if (bitmap != first) bitmap.recycle();
                }
            }
        } finally {
            if (first != null) first.recycle();
        }
    }

    @Test public void randomPairsNeverRepeatImmediately() throws Exception {
        for (Deck deck : Deck.all(context)) {
            List<Deck.Card> previous = java.util.Collections.emptyList();
            for (int i = 0; i < 100; i++) {
                List<Deck.Card> pair = deck.randomPair(previous);
                assertEquals(Math.min(2, deck.cards.size()), pair.size());
                assertEquals(pair.size(), ids(pair).size());
                assertTrue(deck.cards.containsAll(pair));
                if (deck.cards.size() > 2) assertNotEquals(ids(previous), ids(pair));
                deck.remember(context, pair);
                assertEquals(pair, deck.preview(context, DATE));
                previous = pair;
            }
        }
    }

    @Test public void launcherIconIsPackaged() throws Exception {
        Drawable icon = context.getPackageManager().getApplicationIcon(context.getPackageName());
        assertNotNull(icon);
        assertEquals(R.mipmap.ic_launcher, context.getApplicationInfo().icon);
    }

    @Test public void enableAndStopRotationAndKeepHomeWallpaper() throws Exception {
        WallpaperManager manager = WallpaperManager.getInstance(context);
        assertTrue("CI emulator must support wallpaper", manager.isWallpaperSupported());
        assertTrue("CI emulator must allow wallpaper changes", manager.isSetWallpaperAllowed());
        // A fresh API 30 emulator can report ID 0 for its implicit default
        // wallpaper until the wallpaper service initializes persisted state.
        // Establish a known shared home/lock wallpaper in the TEST ONLY, so
        // we can detect an actual home wallpaper replacement on every API.
        Bitmap baseline = Bitmap.createBitmap(1080, 1920, Bitmap.Config.ARGB_8888);
        try {
            baseline.eraseColor(Color.rgb(180, 60, 30));
            int baselineId = manager.setBitmap(baseline, null, false,
                WallpaperManager.FLAG_SYSTEM | WallpaperManager.FLAG_LOCK);
            assertTrue("Baseline wallpaper must be installed", baselineId > 0);
            assertEquals("Baseline home wallpaper ID", baselineId,
                manager.getWallpaperId(WallpaperManager.FLAG_SYSTEM));
        } finally {
            baseline.recycle();
        }
        int homeBefore = manager.getWallpaperId(WallpaperManager.FLAG_SYSTEM);
        int lockBefore = manager.getWallpaperId(WallpaperManager.FLAG_LOCK);
        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(MainActivity.class)) {
            awaitUi(scenario, root -> {
                View image = find(root, v -> v instanceof ImageView && ((ImageView)v).getDrawable() != null);
                View language = find(root, v -> v instanceof Spinner && "Georgian".equals(((Spinner)v).getSelectedItem()));
                View level = find(root, v -> v instanceof Spinner && "Level 1".equals(((Spinner)v).getSelectedItem()));
                View apply = find(root, v -> v instanceof Button && "Apply & enable hourly rotation".contentEquals(((Button)v).getText()));
                return image != null && language != null && level != null && apply != null && apply.isEnabled()
                    && hasText(root, "Active: Georgian — Level 1\nSelection saved.");
            }, "Initial preview and selectors");
            click(scenario, "Apply & enable hourly rotation");
            // WallpaperManager involves a separate system service; slow CI emulators may take
            // longer than ordinary UI operations. Fail immediately on a real application error.
            awaitUi(scenario, root -> {
                View failure = find(root, v -> v instanceof TextView && ((TextView)v).getText().toString().startsWith("Could not apply wallpaper:"));
                if (failure != null) fail(((TextView)failure).getText().toString());
                return hasText(root, "Hourly rotation enabled. Android may delay updates to save battery.")
                    || hasText(root, "Hourly rotation enabled.");
            }, "Enable succeeded", 90000);
            assertTrue(context.getSharedPreferences("locklex", 0).getBoolean("enabled", false));
            assertEquals("Home wallpaper must not change", homeBefore, manager.getWallpaperId(WallpaperManager.FLAG_SYSTEM));
            int lockAfter = manager.getWallpaperId(WallpaperManager.FLAG_LOCK);
            assertTrue("Lock wallpaper must be set", lockAfter > 0);
            assertNotEquals("Lock wallpaper must change", lockBefore, lockAfter);
            awaitWork(true);
            scenario.recreate();
            awaitUi(scenario, root -> hasText(root, "Hourly rotation enabled."), "Enabled state survives recreation");
            click(scenario, "Stop hourly rotation");
            awaitUi(scenario, root -> hasText(root, "Hourly rotation stopped. Existing wallpaper is unchanged."), "Stop succeeded");
            assertFalse(context.getSharedPreferences("locklex", 0).getBoolean("enabled", false));
            awaitWork(false);
            assertEquals(lockAfter, manager.getWallpaperId(WallpaperManager.FLAG_LOCK));
            assertEquals("Stopping rotation must not change the home wallpaper",
                homeBefore, manager.getWallpaperId(WallpaperManager.FLAG_SYSTEM));
            // A subsequent wallpaper update must also preserve the home screen.
            Wallpaper.apply(context, Deck.selected(context));
            assertEquals("Repeated updates must preserve the home wallpaper",
                homeBefore, manager.getWallpaperId(WallpaperManager.FLAG_SYSTEM));
            assertNotEquals("Repeated update must set a new lock wallpaper ID",
                lockAfter, manager.getWallpaperId(WallpaperManager.FLAG_LOCK));
        }
    }


    @Test public void languageChangeRequiresSave() throws Exception {
        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(MainActivity.class)) {
            awaitUi(scenario, root -> hasText(root, "Active: Georgian — Level 1\nSelection saved."), "Initial saved deck");
            scenario.onActivity(activity -> {
                View spinner = find(activity.getWindow().getDecorView(), v -> v instanceof Spinner && "Georgian".equals(((Spinner)v).getSelectedItem()));
                assertNotNull(spinner);
                Spinner selector = (Spinner) spinner;
                for (int i = 0; i < selector.getCount(); i++) if ("Turkish".equals(selector.getItemAtPosition(i))) { selector.setSelection(i); break; }
            });
            awaitUi(scenario, root -> hasText(root, "Active: Georgian — Level 1\nUnsaved selection — save before applying."), "Unsaved Turkish selection");
            assertEquals("ka-1", Deck.selected(context).id);
            scenario.onActivity(activity -> {
                View spinner = find(activity.getWindow().getDecorView(), v -> v instanceof Spinner &&
                    String.valueOf(((Spinner)v).getSelectedItem()).startsWith("Level "));
                assertNotNull(spinner);
                Spinner selector = (Spinner) spinner;
                for (int i = 0; i < selector.getCount(); i++) {
                    if ("Level 2".equals(selector.getItemAtPosition(i))) { selector.setSelection(i); return; }
                }
                fail("Missing Turkish level 2");
            });
            InstrumentationRegistry.getInstrumentation().waitForIdleSync();
            click(scenario, "Save selection");
            awaitUi(scenario, root -> hasText(root, "Active: Turkish — Level 2\nSelection saved."), "Saved Turkish selection");
            assertEquals("tr-2", Deck.selected(context).id);
            scenario.recreate();
            awaitUi(scenario, root -> hasText(root, "Active: Turkish — Level 2\nSelection saved."), "Persisted Turkish selection");
            for (int day = 0; day < 3; day++) {
                assertTrue(Deck.selected(context).daily(DATE.plusDays(day)).stream().allMatch(c -> c.id().startsWith("tr-")));
            }
        }
    }

    private static void assertWallpaperLayout(Bitmap image) {
        int height = image.getHeight();
        int background = Color.rgb(14, 19, 26);
        for (int y = 0; y < height * .24; y += 8) {
            for (int x = 0; x < image.getWidth(); x += 8) assertEquals(background, image.getPixel(x, y));
        }
        for (int y = (int)(height * .87); y < height; y += 8) {
            for (int x = 0; x < image.getWidth(); x += 8) assertEquals(background, image.getPixel(x, y));
        }
        for (int row = 0; row < 2; row++) {
            int bright = 0;
            int start = (int)(height * (.30 + row * .275));
            int end = (int)(height * (.30 + (row + 1) * .275));
            for (int y = start; y < end; y += 4) for (int x = 0; x < image.getWidth(); x += 4) {
                int pixel = image.getPixel(x, y);
                if (Color.red(pixel) > 100 && Color.green(pixel) > 100 && Color.blue(pixel) > 100) bright++;
            }
            assertTrue("Visible vocabulary in row " + row, bright > 10);
        }
    }

    private void awaitWork(boolean active) throws Exception {
        long deadline = SystemClock.elapsedRealtime() + 20000;
        while (SystemClock.elapsedRealtime() < deadline) {
            List<WorkInfo> work = WorkManager.getInstance(context).getWorkInfosForUniqueWork(DailyWorker.NAME).get(5, TimeUnit.SECONDS);
            boolean live = work.stream().anyMatch(w -> !w.getState().isFinished());
            if (live == active) return;
            SystemClock.sleep(200);
        }
        fail("Unexpected WorkManager active state: " + active);
    }

    private static View find(View view, Predicate<View> condition) {
        if (condition.test(view)) return view;
        if (view instanceof ViewGroup) {
            ViewGroup group = (ViewGroup)view;
            for (int i = 0; i < group.getChildCount(); i++) {
                View result = find(group.getChildAt(i), condition);
                if (result != null) return result;
            }
        }
        return null;
    }

    private static boolean hasText(View root, String text) {
        return find(root, v -> v instanceof TextView && text.contentEquals(((TextView)v).getText())) != null;
    }

    private static void click(ActivityScenario<MainActivity> scenario, String text) {
        scenario.onActivity(activity -> {
            View button = find(activity.getWindow().getDecorView(), v -> v instanceof Button && text.contentEquals(((Button)v).getText()));
            assertNotNull("Missing button: " + text, button);
            assertTrue("Disabled button: " + text, button.isEnabled());
            assertTrue(button.performClick());
        });
    }

    private static void awaitUi(ActivityScenario<MainActivity> scenario, Predicate<View> condition, String label) {
        awaitUi(scenario, condition, label, 30000);
    }

    private static void awaitUi(ActivityScenario<MainActivity> scenario, Predicate<View> condition, String label, long timeoutMs) {
        long deadline = SystemClock.elapsedRealtime() + timeoutMs;
        while (SystemClock.elapsedRealtime() < deadline) {
            InstrumentationRegistry.getInstrumentation().waitForIdleSync();
            AtomicBoolean found = new AtomicBoolean();
            scenario.onActivity(activity -> found.set(condition.test(activity.getWindow().getDecorView())));
            if (found.get()) return;
            SystemClock.sleep(200);
        }
        StringBuilder visible = new StringBuilder();
        scenario.onActivity(activity -> collectText(activity.getWindow().getDecorView(), visible));
        fail("Timed out: " + label + "; UI text: " + visible);
    }
    private static void collectText(View view, StringBuilder text) {
        if (view instanceof TextView) text.append(((TextView)view).getText()).append(" | ");
        if (view instanceof ViewGroup) {
            ViewGroup group = (ViewGroup)view;
            for (int i = 0; i < group.getChildCount(); i++) collectText(group.getChildAt(i), text);
        }
    }
}
