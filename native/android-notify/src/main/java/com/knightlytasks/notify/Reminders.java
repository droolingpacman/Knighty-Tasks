package com.knightlytasks.notify;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;

import java.util.HashMap;
import java.util.Map;

/**
 * Scheduled reminders, kept in SharedPreferences as well as AlarmManager so
 * BootReceiver can put them back after a reboot.
 */
final class Reminders {
    static final String EXTRA_ID = "id";
    static final String EXTRA_TITLE = "title";
    static final String EXTRA_BODY = "body";
    private static final String PREFS = "knightly_reminders";
    private static final String SEP = "\u001f";

    private Reminders() {}

    static void schedule(Context context, int id, String title, String body, long atMillis) {
        Context app = context.getApplicationContext();
        prefs(app).edit().putString(key(id), atMillis + SEP + title + SEP + body).apply();
        setAlarm(app, id, title, body, atMillis);
    }

    static void cancel(Context context, int id) {
        Context app = context.getApplicationContext();
        alarms(app).cancel(pending(app, id, "", ""));
        forget(app, id);
    }

    static void forget(Context context, int id) {
        prefs(context.getApplicationContext()).edit().remove(key(id)).apply();
    }

    /** After a reboot: re-arm every reminder still in the future, drop the rest. */
    static void restoreAll(Context context) {
        Context app = context.getApplicationContext();
        long now = System.currentTimeMillis();
        Map<String, ?> all = new HashMap<>(prefs(app).getAll());
        for (Map.Entry<String, ?> e : all.entrySet()) {
            String[] parts = String.valueOf(e.getValue()).split(SEP, 3);
            int id;
            long at;
            try {
                id = Integer.parseInt(e.getKey().substring(2));
                at = Long.parseLong(parts[0]);
            } catch (RuntimeException bad) {
                prefs(app).edit().remove(e.getKey()).apply();
                continue;
            }
            if (parts.length < 3 || at <= now) {
                forget(app, id);
            } else {
                setAlarm(app, id, parts[1], parts[2], at);
            }
        }
    }

    private static void setAlarm(Context app, int id, String title, String body, long atMillis) {
        PendingIntent pi = pending(app, id, title, body);
        AlarmManager am = alarms(app);
        // Inexact but battery-friendly, and needs no exact-alarm permission.
        if (Build.VERSION.SDK_INT >= 23) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi);
        } else {
            am.set(AlarmManager.RTC_WAKEUP, atMillis, pi);
        }
    }

    private static PendingIntent pending(Context app, int id, String title, String body) {
        Intent intent = new Intent(app, ReminderReceiver.class);
        intent.putExtra(EXTRA_ID, id);
        intent.putExtra(EXTRA_TITLE, title);
        intent.putExtra(EXTRA_BODY, body);
        return PendingIntent.getBroadcast(app, id, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static AlarmManager alarms(Context app) {
        return (AlarmManager) app.getSystemService(Context.ALARM_SERVICE);
    }

    private static SharedPreferences prefs(Context app) {
        return app.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private static String key(int id) {
        return "r_" + id;
    }
}
