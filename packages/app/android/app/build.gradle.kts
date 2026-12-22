plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 可选正式签名：CI 注入 key.properties（由 ANDROID_KEYSTORE* secrets 生成）；
// 未提供时 release 沿用 debug 签名，保证产物可直接安装。
val releaseKeyProps: Map<String, String> = run {
    val f = rootProject.file("key.properties")
    if (!f.exists()) emptyMap()
    else f.readLines().mapNotNull { line ->
        val idx = line.indexOf('=')
        if (idx <= 0) null else line.substring(0, idx).trim() to line.substring(idx + 1).trim()
    }.toMap()
}

// Flutter --split-per-abi 传 -Psplit-per-abi=true，此时须用 splits.abi 而非 ndk.abiFilters，
// 否则 AGP 报两者冲突。两种模式均只保留 arm64-v8a / armeabi-v7a。
val splitPerAbi = providers.gradleProperty("split-per-abi").orNull == "true"
val supportedAbis = listOf("arm64-v8a", "armeabi-v7a")

android {
    namespace = "com.huangguo.hg_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.huangguo.hg_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // 体积瘦身：仅保留主流移动端 ABI，剔除 x86/x86_64 模拟器原生库（libmpv 等）
        if (!splitPerAbi) {
            ndk {
                abiFilters += supportedAbis
            }
        }
    }

    splits {
        abi {
            isEnable = splitPerAbi
            if (splitPerAbi) {
                reset()
                include(*supportedAbis.toTypedArray())
                isUniversalApk = false
            }
        }
    }

    signingConfigs {
        val storeFilePath = releaseKeyProps["storeFile"]
        val storePass = releaseKeyProps["storePassword"]
        val keyAliasName = releaseKeyProps["keyAlias"]
        val keyPass = releaseKeyProps["keyPassword"]
        if (storeFilePath != null && storePass != null && keyAliasName != null && keyPass != null) {
            create("release") {
                storeFile = rootProject.file(storeFilePath)
                this.storePassword = storePass
                this.keyAlias = keyAliasName
                this.keyPassword = keyPass
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // 配置 ANDROID_KEYSTORE* secrets 后自动使用正式签名，否则回退 debug 签名
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
