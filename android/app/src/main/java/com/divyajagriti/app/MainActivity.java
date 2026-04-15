package com.divyajagriti.app;

import android.content.Context;
import android.media.AudioManager;
import android.os.Bundle;
import android.view.WindowManager;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String ALARM_CHANNEL = "com.divyajagriti/alarm";
    private static final String AUDIO_CHANNEL  = "com.divyajagriti/audio";

    private AudioManager audioManager;
    private int savedVolume     = -1;
    private int savedRingerMode = -1;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        audioManager = (AudioManager) getSystemService(Context.AUDIO_SERVICE);

        getWindow().addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON  |
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON  |
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED |
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
        );
    }

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        // Alarm UI channel
        new MethodChannel(
            flutterEngine.getDartExecutor().getBinaryMessenger(), ALARM_CHANNEL)
            .setMethodCallHandler((call, result) -> {
                switch (call.method) {
                    case "keepScreenOn":
                        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                        result.success(null); break;
                    case "releaseScreenOn":
                        getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                        result.success(null); break;
                    default:
                        result.notImplemented();
                }
            });

        // Audio override channel — forces alarm volume even in silent/vibrate mode
        new MethodChannel(
            flutterEngine.getDartExecutor().getBinaryMessenger(), AUDIO_CHANNEL)
            .setMethodCallHandler((call, result) -> {
                switch (call.method) {
                    case "setAlarmVolume":
                        setAlarmVolume(); result.success(null); break;
                    case "restoreVolume":
                        restoreVolume();  result.success(null); break;
                    default:
                        result.notImplemented();
                }
            });
    }

    private void setAlarmVolume() {
        if (audioManager == null) return;
        savedRingerMode = audioManager.getRingerMode();
        savedVolume     = audioManager.getStreamVolume(AudioManager.STREAM_ALARM);
        try {
            audioManager.setRingerMode(AudioManager.RINGER_MODE_NORMAL);
        } catch (SecurityException ignored) {}
        int maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM);
        audioManager.setStreamVolume(AudioManager.STREAM_ALARM, maxVol, 0);
    }

    private void restoreVolume() {
        if (audioManager == null) return;
        if (savedVolume >= 0)
            audioManager.setStreamVolume(AudioManager.STREAM_ALARM, savedVolume, 0);
        if (savedRingerMode >= 0) {
            try { audioManager.setRingerMode(savedRingerMode); }
            catch (SecurityException ignored) {}
        }
        savedVolume = savedRingerMode = -1;
    }
}
