# -------------------------------------------------------------
# PhysioPrime Android ProGuard & R8 Optimization Rules
# -------------------------------------------------------------

# Flutter Engine & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# Razorpay Flutter Gateway
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**
-keepclasseswithmembers class * {
    public void onPaymentSuccess(java.lang.String);
    public void onPaymentError(int, java.lang.String);
    public void onPaymentSuccess(java.lang.String, com.razorpay.PaymentData);
    public void onPaymentError(int, java.lang.String, com.razorpay.PaymentData);
}

# WebRTC & WebView Telehealth Interfaces
-dontwarn org.webrtc.Dav1dDecoder$Natives
-keepattributes JavascriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class android.webkit.** { *; }
-dontwarn android.webkit.**

# Google Play Services & Firebase Push Notifications
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Secure Storage (Android KeyStore / EncryptedSharedPreferences)
-keep class androidx.security.crypto.** { *; }
-dontwarn androidx.security.crypto.**

# Jitsi Meet SDK & React Native Modules
-keep class org.jitsi.meet.sdk.** { *; }
-dontwarn org.jitsi.meet.sdk.**
-keep class com.facebook.react.** { *; }
-dontwarn com.facebook.react.**
-keep class com.dropbox.core.** { *; }
-dontwarn com.dropbox.core.**
