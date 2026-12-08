# ---------------------------------------------------------------
# Flutter engine / embedding
# ---------------------------------------------------------------
-keep class io.flutter.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# ---------------------------------------------------------------
# Google Play Core (deferred components)
# ---------------------------------------------------------------
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# ---------------------------------------------------------------
# AndroidX FileProvider — لازم برای share_plus / path_provider
# ---------------------------------------------------------------
-keep class androidx.core.content.FileProvider { *; }
-keep class * extends androidx.core.content.FileProvider { *; }

# ---------------------------------------------------------------
# حفظ اطلاعات لازم برای reflection پلاگین‌ها
# ---------------------------------------------------------------
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses,EnclosingMethod
-keepattributes SourceFile,LineNumberTable

# ---------------------------------------------------------------
# نادیده‌گرفتن وابستگی‌های اختیاری
# ---------------------------------------------------------------
-dontwarn org.jetbrains.annotations.**
-dontwarn javax.annotation.**
-dontwarn kotlin.**
-dontwarn kotlinx.**