# Flutter local notifications
-keep class com.dexterous.** { *; }

# Keep alarm receiver
-keep class com.divyajagriti.app.BootReceiver { *; }
-keep class com.divyajagriti.app.MainActivity { *; }

# Keep sensors
-keep class com.google.android.** { *; }

# General Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**
