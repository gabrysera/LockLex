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
        DisplayMetrics m = context.getResources().getDisplayMetrics();
        int w = 1080, h = Math.round(w * Math.max(1.8f, (float)m.heightPixels / Math.max(1, m.widthPixels)));
        Bitmap bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap); canvas.drawColor(Color.rgb(14,19,26));
        Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG); paint.setTypeface(Typeface.create("sans-serif", Typeface.NORMAL));
        float left = w * .065f, usable = w - left * 2, top = h * .29f;
        List<Deck.Card> cards = deck.daily(date);
        float row = h * .60f / Math.max(cards.size(), 1);
        draw(canvas, paint, deck.title.toUpperCase(java.util.Locale.ROOT), left, top - 44, usable, 29, Color.LTGRAY);
        for (int i = 0; i < cards.size(); i++) {
            Deck.Card c = cards.get(i); float y = top + i * row;
            draw(canvas, paint, c.front(), left, y, usable, Math.min(54, row * .42f), Color.WHITE);
            String translation = c.reading().isEmpty() ? c.back() : c.reading() + "  ·  " + c.back();
            draw(canvas, paint, translation, left, y + row * .52f, usable, Math.min(37, row * .30f), Color.rgb(178,214,217));
        }
        return bitmap;
    }
    private static void draw(Canvas canvas, Paint paint, String s, float x, float y, float maxWidth, float font, int color) {
        paint.setColor(color); paint.setTextSize(font);
        while (paint.measureText(s) > maxWidth && paint.getTextSize() > 12) paint.setTextSize(paint.getTextSize() - 1);
        canvas.drawText(s, x, y - paint.ascent(), paint);
    }
    static void apply(Context context, Deck deck) throws Exception {
        WallpaperManager manager = WallpaperManager.getInstance(context);
        if (!manager.isWallpaperSupported() || !manager.isSetWallpaperAllowed()) throw new IllegalStateException("Wallpaper changes are not allowed on this device");
        Bitmap bitmap = render(context, deck, LocalDate.now());
        long start = SystemClock.elapsedRealtime();
        try {
            Log.i("LockLex", "Applying lock wallpaper for " + deck.id);
            int id = manager.setBitmap(bitmap, null, false, WallpaperManager.FLAG_LOCK);
            if (id <= 0) throw new java.io.IOException("Wallpaper service did not return a valid wallpaper ID: " + id);
            Log.i("LockLex", "Lock wallpaper set: id=" + id + ", elapsedMs=" + (SystemClock.elapsedRealtime() - start));
        } finally { bitmap.recycle(); }
    }
}
