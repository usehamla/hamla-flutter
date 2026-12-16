// The Flutter plugin around Hamla's Android SDK (github.com/usehamla/hamla-android).
// Shaped like Flutter's own plugin template, so it builds on AGP 8 and 9.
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

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("io.hamla:hamla:0.1.1")
}
