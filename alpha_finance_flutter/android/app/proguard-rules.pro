# Optional ML Kit script recognizer options not bundled in Latin-only build
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep ALL ML Kit & Firebase ComponentRegistrars (prevents R8 stripping <init>()
# causing ComponentDiscovery failures & NullPointerException on OCR!)
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
    *;
}
-keep class com.google.firebase.components.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_bundled_common.** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.tasks.** { *; }
-keep class com.google.android.gms.dynamite.** { *; }
-keep class com.google.android.odml.** { *; }
-keep class com.google.android.libraries.vision.** { *; }

# Optional PDFBox JPEG2000 dependency not bundled in this build
-dontwarn com.gemalto.jp2.**
-keep class com.tom_roush.pdfbox.** { *; }
-dontwarn com.tom_roush.pdfbox.**

# Keep AndroidX Biometric, Secure Storage, Tink, WorkManager & app MethodChannels
-keep class androidx.biometric.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class androidx.work.** { *; }
-keep class com.alphafinance.alpha_finance.** { *; }

# Keep native JNI & reflection attributes
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,Exceptions
-keepclasseswithmembernames class * {
    native <methods>;
}
