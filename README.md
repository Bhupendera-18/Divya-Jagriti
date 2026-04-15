# 🕉️ Divya Jagriti — Smart Wake-Up Alarm

> *दिव्य जागृति* — "Divine Awakening"
> An alarm app that ensures you are truly awake before you can dismiss it.

---

## ✨ Features

| Feature | Details |
|---|---|
| **Multiple Alarms** | Create, edit, toggle, delete unlimited alarms |
| **Repeat Days** | Daily / weekdays / weekends / custom days |
| **Custom Tone** | Pick any MP3/WAV from device storage |
| **No Snooze** | Alarm dismissed *only* after completing all challenges |
| **5 Challenge Types** | Math (5 questions), Writing, Memory Recall, Pattern, Physical Steps |
| **Background Alarm** | Works when app is killed — uses `alarm` package with `AlarmManager` |
| **Boot Recovery** | Alarms re-register after phone restart |
| **Silent Override** | Plays at full volume even in silent/vibrate mode |
| **Lock Screen** | Alarm appears on lock screen, turns screen on |

---

## 🧠 Challenge Types

### ➗ Math Challenge
- Solve **5 consecutive** math problems to dismiss the alarm
- Progress shown as dots (● ● ○ ○ ○) and "X of 5" counter
- Each correct answer immediately loads the next question
- **Easy**: `12 + 8`, `30 − 14`
- **Medium**: `23 × 7`, `(15 − 8) × 9`
- **Hard**: `(45 × 3) − 27 ÷ 3`

### ✍️ Writing Challenge
You set a custom paragraph/affirmation during alarm setup. At wake-up, you must retype it exactly.
- Full keyboard with hide button (▼) to reveal submit button
- Content scrolls up when keyboard appears — submit is always reachable
- Tap anywhere outside the field to dismiss the keyboard

### 🧠 Memory Recall
A sequence of 5 words is shown for 5 seconds. You must recall and type them in order.
- **New** button: generates a fresh sequence without penalty — shows it for 5 seconds again

### 🔷 Pattern Recognition
Arithmetic, geometric, Fibonacci, and square sequences. Find the next number.
- **New** button: generates a fresh pattern if stuck
- **Hint** button: reveals the pattern rule

### 🚶 Physical Activity
Walk 10–100 steps (configurable). Uses the accelerometer — you physically have to move.

---

## 🛠️ Setup & Build

### Prerequisites

```bash
flutter --version   # Flutter 3.19+ required
java --version      # Java 11+ required (Java 21 recommended — use Android Studio JBR)
```

### 1. Install Dependencies

```bash
cd divya_jagriti
flutter pub get
```

### 2. Add a Default Alarm Sound

Place an MP3 file named `default_alarm.mp3` in:
```
assets/sounds/default_alarm.mp3
```

You can use any royalty-free alarm sound. The app uses this as fallback when no custom tone is set.

### 3. Android Permissions Setup

On first launch, go to **🛡️ Permissions** (shield icon) and grant:
- Notifications
- Exact Alarms (`SCHEDULE_EXACT_ALARM`)
- Storage / Media Audio
- Activity Recognition (for step challenge)

For Android 12+, also go to:
**Settings → Apps → Divya Jagriti → Battery → Unrestricted**

> **Important**: For the alarm to ring reliably, also enable Autostart for the app in your device's battery/power settings (required on Xiaomi, OnePlus, Samsung, etc.).

### 4. Build the APK

> **Note**: The system `java` must be Java 11+. If it's Java 8, prepend the Android Studio JBR:
> ```powershell
> $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
> $env:PATH = "$env:JAVA_HOME\bin;" + $env:PATH
> ```

```bash
# Release APK (for daily use)
flutter build apk --release

# Output location:
# build/app/outputs/flutter-apk/app-release.apk
```

### 5. Install on Device

Transfer the APK to your device and enable **"Install from unknown sources"** in Settings, or use:

```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## 📱 Usage Guide

### Creating an Alarm
1. Tap **New Alarm**
2. Set time by typing in the **HH** and **MM** fields directly, or tap a quick preset (5:00, 5:30, 6:00…)
3. Set label (e.g. "Morning Sadhana")
4. Choose repeat days or leave blank for a one-time alarm
5. Optionally select a custom audio file from device storage
6. Select **at least one** challenge
7. Configure challenge settings (math difficulty, writing prompt, steps count)
8. Tap **Set Alarm ✓** or the **Save** button in the top-right

### Testing an Alarm
**Long-press** any alarm card to immediately launch the ringing/challenge screen.

### Managing Alarms
- **Tap** a card → edit alarm
- **Toggle switch** → enable/disable
- **Trash icon** → delete

### Keyboard Tips (Challenge Screens)
- Tap the **▼ (hide keyboard)** icon in any text field to dismiss the keyboard and see the full screen
- Tap anywhere outside a text field to dismiss the keyboard
- Press the keyboard's **Done** key to submit your answer directly

---

## 🏗️ Architecture

```
lib/
├── main.dart                    # App entry + Alarm.ringStream listener → navigates to ringing screen
├── models/
│   └── alarm_model.dart         # Data model + serialization
├── services/
│   ├── alarm_scheduler.dart     # alarm package scheduling (AlarmManager-based)
│   ├── challenge_generator.dart # Math / pattern / memory generators
│   ├── audio_service.dart       # just_audio playback + volume override
│   └── database_service.dart    # SQLite via sqflite
├── providers/
│   └── alarm_provider.dart      # ChangeNotifier state management
├── screens/
│   ├── home_screen.dart         # Alarm list
│   ├── alarm_editor_screen.dart # Create / edit alarm
│   ├── alarm_ringing_screen.dart# Active alarm + challenge UI
│   └── permissions_screen.dart  # Permission grant UI
├── widgets/
│   ├── alarm_card.dart          # Alarm list card
│   └── starfield_background.dart# Animated canvas background
└── utils/
    └── app_theme.dart           # Colors, typography, theme

android/
├── app/src/main/
│   ├── AndroidManifest.xml      # All permissions + services declared
│   └── java/com/divyajagriti/app/
│       ├── MainActivity.java    # Wake lock + audio volume override
│       └── BootReceiver.java    # Re-register alarms on boot
```

---

## ⚙️ Key Technical Decisions

| Problem | Solution |
|---|---|
| Alarm must ring even when app is killed | `alarm` package using Android `AlarmManager` with exact timing + foreground service |
| Navigate to challenge screen when alarm fires | `Alarm.ringStream` listened in `main.dart`; pushes `AlarmRingingScreen` via global `navigatorKey` |
| Override silent mode | `AudioManager.STREAM_ALARM` via platform channel — alarm stream ignores ringer mode |
| No snooze bypass | `PopScope(canPop: false)` + no dismiss button until all challenges complete |
| Boot recovery | `BootReceiver` → restarts app → `AlarmScheduler` re-registers from `alarm` package storage |
| Exact timing on Android 12+ | `SCHEDULE_EXACT_ALARM` + `USE_EXACT_ALARM` permissions |
| Physical challenge | `sensors_plus` accelerometer with debounced step detection |
| Keyboard covers content on challenge screens | `resizeToAvoidBottomInset: true` + `CustomScrollView/SliverFillRemaining` |
| Core library desugaring (flutter_local_notifications) | `coreLibraryDesugaringEnabled true` + `desugar_jdk_libs:2.0.4` dependency |

---

## 🔒 No-Bypass Guarantee

- Back button is **disabled** on ringing screen (`PopScope(canPop: false)`)
- No snooze or dismiss button — only the submit button after completing challenges
- Wrong answers keep the alarm ringing
- Math challenge requires **5 consecutive correct answers**
- Screen stays on during alarm (`FLAG_KEEP_SCREEN_ON`)

---

## 🎨 Design Language

- **Palette**: Midnight blue + saffron gold + ivory — inspired by Brahma Muhurta (pre-dawn spiritual hour)
- **Typography**: Cormorant Garamond (headings) + Nunito Sans (body) + Tiro Devanagari Hindi (Sanskrit text)
- **Background**: Procedural twinkling starfield (custom `CustomPainter`)
- **Motion**: Pulsing Om symbol, challenge progress animations

---

## 📋 Permissions Reference

| Permission | Why |
|---|---|
| `RECEIVE_BOOT_COMPLETED` | Re-register alarms after restart |
| `WAKE_LOCK` | Keep CPU alive during alarm |
| `USE_FULL_SCREEN_INTENT` | Show alarm on lock screen |
| `FOREGROUND_SERVICE` | Keep alarm service alive |
| `SCHEDULE_EXACT_ALARM` | Precise alarm timing (Android 12+) |
| `READ_MEDIA_AUDIO` | Custom alarm tone selection |
| `ACTIVITY_RECOGNITION` | Step-count physical challenge |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | Prevent system from killing the alarm |

---

## 🔧 Known Build Requirements

| Issue | Fix |
|---|---|
| `flutter_vibrate` uses old `compileSdkVersion 30` | Patched to `34` in pub cache (`~/.pub-cache/hosted/pub.dev/flutter_vibrate-1.4.0/android/build.gradle`) |
| AGP 8.3 requires Java 11+ | Use Android Studio JBR (`C:\Program Files\Android\Android Studio\jbr`) |
| `shrinkResources` error without minify | `shrinkResources false` in `app/build.gradle` release block |
| Gradle 8.4 + AGP 8.3 validation warning | Pass `--android-skip-build-dependency-validation` to flutter build |

---

## 🚀 Future Enhancements

- [ ] Voice challenge (speak a phrase to dismiss)
- [ ] QR code challenge (scan a code in another room)
- [ ] Alarm statistics (how long to solve each challenge)
- [ ] Multiple sequential challenges with increasing difficulty if taking too long
- [ ] Widget for home screen showing next alarm
- [ ] Backup / restore alarm configurations
