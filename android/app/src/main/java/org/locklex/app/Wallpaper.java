package org.locklex.app;

import android.app.WallpaperManager;
import android.content.Context;
import android.graphics.*;
import android.util.DisplayMetrics;
import android.util.Log;
import android.os.SystemClock;
import java.time.LocalDate;
import java.util.List;

final class Wallpaper {
    static Bitmap render(Context context, Deck deck, LocalDate date) {
        return render(context, deck, deck.daily(date));
    }
    static Bitmap render(Context context, Deck deck, List<Deck.Card> cards) {
        DisplayMetrics m = context.getResources().getDisplayMetrics();
        int w = 1080, h = Math.round(w * Math.max(1.8f, (float)m.heightPixels / Math.max(1, m.widthPixels)));
        Bitmap bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap); canvas.drawColor(Color.rgb(14,19,26));
        Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        int primary = Color.rgb(248,245,236), secondary = Color.rgb(170,205,195);
        int separator = Color.rgb(42,54,60);
        Typeface normal = Typeface.create("sans-serif", Typeface.NORMAL);
        Typeface medium = Typeface.create("sans-serif-medium", Typeface.NORMAL);
        float left = w * .085f, usable = w - left * 2, top = h * .30f;
        float row = h * .55f / Math.max(cards.size(), 1);
        draw(canvas, paint, deck.language.toUpperCase(java.util.Locale.ROOT) + "  /  LEVEL " + deck.level,
            left, top - 60, usable * .68f, 30, secondary, medium, false);
        draw(canvas, paint, cards.size() == 1 ? "1 CARD" : cards.size() + " CARDS", left + usable * .70f, top - 60,
            usable * .30f, 27, secondary, medium, true);
        rule(canvas, paint, left, top - 14, usable, separator);
        for (int i = 0; i < cards.size(); i++) {
            Deck.Card c = cards.get(i); float y = top + i * row;
            draw(canvas, paint, c.front(), left, y + row * .13f, usable,
                Math.min(88, row * .22f), primary, medium, false);
            String translation = c.reading().isEmpty() ? c.back() : c.reading() + "  ·  " + c.back();
            draw(canvas, paint, translation, left, y + row * .39f, usable,
                Math.min(54, row * .14f), secondary, normal, false);
            if (i < cards.size() - 1) rule(canvas, paint, left, y + row - 4, usable, separator);
        }
        return bitmap;
    }
    private static void rule(Canvas canvas, Paint paint, float x, float y, float width, int color) {
        paint.setColor(color);
        canvas.drawRect(x, y, x + width, y + 1.5f, paint);
    }
    private static void draw(Canvas canvas, Paint paint, String s, float x, float y, float maxWidth,
                             float font, int color, Typeface typeface, boolean rightAligned) {
        paint.setTypeface(typeface);
        paint.setColor(color); paint.setTextSize(font);
        while (paint.measureText(s) > maxWidth && paint.getTextSize() > 12) paint.setTextSize(paint.getTextSize() - 1);
        canvas.drawText(s, rightAligned ? x + maxWidth - paint.measureText(s) : x, y - paint.ascent(), paint);
    }
    static synchronized void apply(Context context, Deck deck) throws Exception {
        WallpaperManager manager = WallpaperManager.getInstance(context);
        if (!manager.isWallpaperSupported() || !manager.isSetWallpaperAllowed()) throw new IllegalStateException("Wallpaper changes are not allowed on this device");
        List<Deck.Card> pair = deck.randomPair(deck.lastPair(context));
        Bitmap bitmap = render(context, deck, pair);
        long start = SystemClock.elapsedRealtime();
        try {
            Log.i("LockLex", "Applying lock wallpaper for " + deck.id);
            int id = manager.setBitmap(bitmap, null, false, WallpaperManager.FLAG_LOCK);
            if (id <= 0) throw new java.io.IOException("Wallpaper service did not return a valid wallpaper ID: " + id);
            deck.remember(context, pair);
            Log.i("LockLex", "Lock wallpaper set: id=" + id + ", elapsedMs=" + (SystemClock.elapsedRealtime() - start));
        } finally { bitmap.recycle(); }
    }
}
