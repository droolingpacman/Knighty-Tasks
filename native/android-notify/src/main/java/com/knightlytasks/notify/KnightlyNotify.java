package com.knightlytasks.notify;

import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Build;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * The "KnightlyNotify" singleton the game calls (scripts/systems/notifier.gd).
 * Schedules local reminders with AlarmManager; nothing leaves the phone.
 */
public class KnightlyNotify extends GodotPlugin {
    private static final String PERMISSION = "android.permission.POST_NOTIFICATIONS";
    private static final int PERMISSION_REQUEST = 4242;

    public KnightlyNotify(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "KnightlyNotify";
    }

    /** Shows a notification `delaySeconds` from now. Reusing an id replaces it. */
    @UsedByGodot
    public void schedule(int id, String title, String body, int delaySeconds) {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        long at = System.currentTimeMillis() + Math.max(delaySeconds, 1) * 1000L;
        Reminders.schedule(activity, id, title, body, at);
    }

    @UsedByGodot
    public void cancel(int id) {
        Activity activity = getActivity();
        if (activity != null) {
            Reminders.cancel(activity, id);
        }
    }

    @UsedByGodot
    public boolean hasPermission() {
        Activity activity = getActivity();
        if (activity == null || Build.VERSION.SDK_INT < 33) {
            return true;
        }
        return activity.checkSelfPermission(PERMISSION) == PackageManager.PERMISSION_GRANTED;
    }

    /** Android 13+ shows the system "Allow notifications?" prompt. */
    @UsedByGodot
    public void requestPermission() {
        Activity activity = getActivity();
        if (activity != null && Build.VERSION.SDK_INT >= 33 && !hasPermission()) {
            activity.requestPermissions(new String[] {PERMISSION}, PERMISSION_REQUEST);
        }
    }
}
