// The Flutter plugin around Hamla's Android SDK (github.com/usehamla/hamla-android).
// Builds in apps on AGP 8 and 9 (checked with Flutter 3.38 / AGP 8.11 and the app's Flutter).
group = "io.hamla.sdk.flutter"
version = "0.1.1"

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:9.1.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.0")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        // Until the SDK is on Maven Central: `gradle publishToMavenLocal` in packages/hamla-app-sdk/android.
        mavenLocal()
    }
}

plugins {
    id("com.android.library")
}

// AGP 9 compiles Kotlin itself. On AGP 8 (every Flutter app made before AGP 9)
// the plugin applies Kotlin's own Android plugin, or its Kotlin does not compile.
if (com.android.Version.ANDROID_GRADLE_PLUGIN_VERSION.substringBefore('.').toInt() < 9) {
    apply(plugin = "org.jetbrains.kotlin.android")
}

android {
    namespace = "io.hamla.sdk.flutter"
    compileSdk = 36
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    sourceSets {
        getByName("main") { java.srcDirs("src/main/kotlin") }
    }
    defaultConfig { minSdk = 21 }
}

tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
    compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
}

dependencies {
    implementation("io.hamla:hamla:0.1.1")
}
