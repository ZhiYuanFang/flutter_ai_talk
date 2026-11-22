# sherpa-onnx / ONNX Runtime（横屏 KWS）
-keep class com.k2fsa.sherpa.onnx.** { *; }
-dontwarn com.k2fsa.sherpa.onnx.**
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
-keep class com.sun.jna.** { *; }
-keepclassmembers class * extends com.sun.jna.** { public *; }


-keep class com.fzy.pangbao.PangbaoWidgetSmallProvider { *; }
-keep class com.fzy.pangbao.PangbaoWidgetMediumProvider { *; }
-keep class com.fzy.pangbao.PangbaoWidgetLargeProvider { *; }
-keep class com.fzy.pangbao.PangbaoWidgetRenderer { *; }
-keep class com.fzy.pangbao.PangbaoWidgetBitmaps { *; }
# 原生首启隐私门闩（LAUNCHER）
-keep class com.fzy.pangbao.PrivacyConsentActivity { *; }
-keep class com.fzy.pangbao.PrivacyPolicyConsentPrefs { *; }
# home_widget 交互跳过：BackgroundReceiver / JobIntentService
-keep class es.antonborri.home_widget.HomeWidgetBackgroundReceiver { *; }
-keep class es.antonborri.home_widget.HomeWidgetBackgroundService { *; }

# china_push + 厂商 SDK
-keep class com.huarenkeji.china_push.** { *; }
-keep class com.huawei.hms.** { *; }
-keep class com.huawei.agconnect.** { *; }
-keep class com.xiaomi.mipush.sdk.** { *; }
-keep class com.xiaomi.push.** { *; }
-keep class com.heytap.msp.** { *; }
-keep class com.heytap.mcssdk.** { *; }
-keep class com.vivo.push.** { *; }
-keep class com.hihonor.push.** { *; }

# HMS references EMUI-only APIs (e.g. BuildEx) absent on non-Huawei ROMs.
# AGP 8+ R8 full mode treats these optional refs as errors; safe to suppress.
-dontwarn com.huawei.android.os.**
-dontwarn com.huawei.libcore.io.**
-dontwarn com.huawei.hms.**
-dontwarn com.huawei.agconnect.**
-dontwarn com.hihonor.**
-dontwarn com.heytap.**
-dontwarn com.vivo.**
-dontwarn com.xiaomi.**

# HiAnalytics optional HMS deps (referenced by hms framework; not bundled with push SDK).
-dontwarn com.huawei.hianalytics.process.HiAnalyticsConfig$Builder
-dontwarn com.huawei.hianalytics.process.HiAnalyticsConfig
-dontwarn com.huawei.hianalytics.process.HiAnalyticsInstance$Builder
-dontwarn com.huawei.hianalytics.process.HiAnalyticsInstance
-dontwarn com.huawei.hianalytics.process.HiAnalyticsManager
-dontwarn com.huawei.hianalytics.util.HiAnalyticTools

# 支付宝 SDK（tobias / Alipay SDK）
-keep class com.alipay.** { *; }
-keep class com.alipay.sdk.** { *; }
-dontwarn com.alipay.**
