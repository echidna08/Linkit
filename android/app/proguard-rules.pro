## Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

## Hive
-keep class * extends com.google.crypto.tink.shaded.protobuf.GeneratedMessageLite { *; }

## RevenueCat
-keep class com.revenuecat.purchases.** { *; }

## Sentry
-keep class io.sentry.** { *; }
-dontwarn io.sentry.**

## General
-dontwarn com.google.android.play.core.**
-dontwarn kotlin.**
