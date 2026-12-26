# Reglas ProGuard / R8 para Inbly (Flutter + Google Play Billing + OkHttp/Supabase)
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class pe.inbly.app.** { *; }

# Google Play Billing Library
-keep class com.android.billingclient.api.** { *; }
-dontwarn com.android.billingclient.api.**

# Flutter Play Store deferred components (clases opcionales no usadas)
-dontwarn com.google.android.play.core.**

# Supresión de warnings conocidos en librerías embebidas
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
