import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:developer';

class AudioService {
  static AudioPlayer? _player;
  static const _platform = MethodChannel('com.divyajagriti/audio');

  static Future<void> playAlarm(String? audioPath) async {
    await stopAlarm();
    _player = AudioPlayer();

    try {
      // Set audio to max volume, override silent mode via Android
      await _setAlarmVolume();

      if (audioPath != null) {
        await _player!.setFilePath(audioPath);
      } else {
        // Use bundled default tone
        await _player!.setAsset('assets/sounds/default_alarm.mp3');
      }

      await _player!.setLoopMode(LoopMode.one);
      await _player!.play();
      log('AudioService: playing alarm');
    } catch (e) {
      log('AudioService error: $e — trying fallback');
      try {
        await _player!.setAsset('assets/sounds/default_alarm.mp3');
        await _player!.setLoopMode(LoopMode.one);
        await _player!.play();
      } catch (e2) {
        log('AudioService fallback also failed: $e2');
      }
    }
  }

  static Future<void> stopAlarm() async {
    try {
      await _player?.stop();
      await _player?.dispose();
      _player = null;
      await _restoreVolume();
    } catch (e) {
      log('AudioService stopAlarm error: $e');
    }
  }

  static Future<void> previewAudio(String path) async {
    await stopAlarm();
    _player = AudioPlayer();
    try {
      await _player!.setFilePath(path);
      await _player!.play();
      // Auto-stop after 10 seconds for preview
      Future.delayed(const Duration(seconds: 10), stopAlarm);
    } catch (e) {
      log('AudioService preview error: $e');
    }
  }

  static Future<void> _setAlarmVolume() async {
    try {
      await _platform.invokeMethod('setAlarmVolume');
    } catch (_) {}
  }

  static Future<void> _restoreVolume() async {
    try {
      await _platform.invokeMethod('restoreVolume');
    } catch (_) {}
  }

  static bool get isPlaying => _player?.playing ?? false;
}
