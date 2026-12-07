-printconfiguration build/outputs/fullProguardConfig.pro

-dontshrink
-repackageclasses 'com.donut.wxd81b46767e6e3c41'

# ★ 支付宝 SDK 保留规则（20261204 新增，防止混淆后真机找不到类）★
-keep class com.alipay.sdk.** { *; }
-keep class com.alipay.** { *; }
-keep class com.ut.device.** { *; }
-keep class com.ta.utdid2.** { *; }
-dontwarn com.alipay.**
-dontwarn com.ut.device.**
-dontwarn com.ta.utdid2.**




