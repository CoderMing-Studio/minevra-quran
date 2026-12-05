# Keep Flutter wrapper classes and native entry points.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
# Preserve sqlite3 / sqlite3_flutter_libs / JNI & JNA classes under R8 minification
-keep class io.sqlite3.** { *; }
-keep class com.sun.jna.** { *; }
-dontwarn com.sun.jna.**
-dontwarn org.sqlite.**
# Flutter deferred components için kullanılmayan Play Core sınıflarını yoksay
-dontwarn com.google.android.play.core.**
