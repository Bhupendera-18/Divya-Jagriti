package com.divyajagriti.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.util.Log;

/**
 * Re-registers all alarms after device boot.
 * Alarms are persisted in SharedPreferences by Flutter via alarm_scheduler.dart.
 * On boot, this receiver starts the main activity which will reload and reschedule alarms.
 */
public class BootReceiver extends BroadcastReceiver {
    private static final String TAG = "DivyaJagriti";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action) ||
            "android.intent.action.LOCKED_BOOT_COMPLETED".equals(action) ||
            "android.intent.action.QUICKBOOT_POWERON".equals(action)) {

            Log.i(TAG, "Boot completed — re-registering alarms");

            // Start the Flutter engine in background to re-register alarms
            Intent reregisterIntent = new Intent(context, MainActivity.class);
            reregisterIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            reregisterIntent.putExtra("boot_reschedule", true);
            context.startActivity(reregisterIntent);
        }
    }
}
