package org.locklex.app;

import android.content.Context;
import androidx.annotation.NonNull;
import androidx.work.*;
import java.util.concurrent.TimeUnit;

public final class DailyWorker extends Worker {
    static final String NAME = "locklex-daily";
    public DailyWorker(@NonNull Context context, @NonNull WorkerParameters params) { super(context, params); }
    @NonNull @Override public Result doWork() {
        Context context = getApplicationContext();
        if (!context.getSharedPreferences("locklex", 0).getBoolean("enabled", false)) return Result.success();
        try { Wallpaper.apply(context, Deck.selected(context)); return Result.success(); }
        catch (Exception e) { return getRunAttemptCount() < 3 ? Result.retry() : Result.failure(); }
    }
    static void start(Context context) {
        PeriodicWorkRequest work = new PeriodicWorkRequest.Builder(DailyWorker.class, 24, TimeUnit.HOURS)
            .setInitialDelay(24, TimeUnit.HOURS).build();
        WorkManager.getInstance(context).enqueueUniquePeriodicWork(NAME, ExistingPeriodicWorkPolicy.KEEP, work);
    }
    static void stop(Context context) { WorkManager.getInstance(context).cancelUniqueWork(NAME); }
}
