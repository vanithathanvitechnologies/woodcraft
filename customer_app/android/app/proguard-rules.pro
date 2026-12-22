# Keep flutter_local_notifications models & Gson reflection for release builds
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*

# Keep Firebase Messaging & Flutter plugin classes
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.google.firebase.messaging.** { *; }
