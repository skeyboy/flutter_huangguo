# R8 完整模式（release）保留规则：
# 仅保留 Flutter 引擎桥接、插件注册、原生 JNI 回调等反射/动态入口，
# 其余业务代码与资源交由 R8 裁剪混淆以实现瘦身与启动提速。

# Flutter 引擎与插件桥接
-keep class io.flutter.** { *; }
-keep class **.GeneratedPluginRegistrant { *; }
-keep class com.huangguo.hg_app.** { *; }

# media_kit / libmpv JNI 原生回调（method channel + native helper）
-keep class com.alexmercerind.** { *; }
-keep class org.libmpv.** { *; }

# 保留注解、泛型签名与内部类信息（Retrofit / freezed / get_it 反射兼容）
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keepattributes RuntimeVisibleAnnotations, RuntimeVisibleParameterAnnotations
-keepattributes SourceFile, LineNumberTable

# 保留 native 方法及其类名，避免 JNI 符号查找失败
-keepclasseswithmembernames class * {
    native <methods>;
}

-dontwarn io.flutter.**
-dontwarn com.alexmercerind.**
-dontwarn org.libmpv.**
