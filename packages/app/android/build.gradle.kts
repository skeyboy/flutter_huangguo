import com.android.build.api.dsl.LibraryExtension

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// 兼容较老的第三方 Android 插件（如 install_plugin 2.1.0 未声明 namespace）
subprojects {
    afterEvaluate {
        val androidExt = extensions.findByName("android")
        if (androidExt is LibraryExtension) {
            if (androidExt.namespace == null) {
                val manifest = file("src/main/AndroidManifest.xml")
                val pkg = if (manifest.exists()) {
                    Regex("""package="([^"]+)"""")
                        .find(manifest.readText())
                        ?.groupValues
                        ?.get(1)
                } else {
                    null
                }
                androidExt.namespace = pkg
                    ?: "com.huangguo.${project.name.replace(Regex("[^a-zA-Z0-9_]"), "_")}"
            }
            // permission_handler_android 14.2.1 引用 Android 37 的 CINNAMON_BUN /
            // ACCESS_LOCAL_NETWORK，所有库需与 app 一致使用 37。
            androidExt.compileSdk = 37
            androidExt.compileOptions.sourceCompatibility = JavaVersion.VERSION_17
            androidExt.compileOptions.targetCompatibility = JavaVersion.VERSION_17
        }
        plugins.withId("org.jetbrains.kotlin.android") {
            extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension> {
                compilerOptions.jvmTarget.set(
                    org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17,
                )
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
