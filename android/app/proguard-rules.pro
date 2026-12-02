# ============================================================================
# R8 rules for Blorple (release builds)
# ============================================================================
# Keep this file small. Flutter's Gradle plugin, AndroidX, Play services,
# ML Kit, WorkManager, Gson, OkHttp and ObjectBox ship their own consumer
# rules, and manifest components are kept automatically by AAPT. Add a rule
# here only for code that is reached by reflection or JNI and is not covered
# by those, and scope it to the exact package or class.
# ============================================================================

# --- Crash symbolication ----------------------------------------------------
# Line numbers stay (mapped through mapping.txt uploaded to Play Console);
# the original source file names are replaced.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Generic signatures and annotations are read at runtime by Gson TypeTokens
# (flutter_local_notifications scheduled notifications) and AndroidX.
-keepattributes Signature,*Annotation*,InnerClasses,EnclosingMethod

# --- JNI --------------------------------------------------------------------
# Native code binds to these by name.
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}

# --- flutter_local_notifications --------------------------------------------
# Scheduled notifications are persisted with Gson and read back by field
# name after a reboot.
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }

# --- Flutter deferred components ---------------------------------------------
# The engine references Play Core split install classes the app never ships.
-dontwarn com.google.android.play.core.**

# --- Release logging ----------------------------------------------------------
# Strip verbose, debug and info logging from release builds. Warnings and
# errors stay for diagnosable crash reports.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
