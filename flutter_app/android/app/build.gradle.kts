plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.perinidev.prisma_pour"
    // New Google Play releases must target Android 16 (API 36) or newer.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent Play package ID: do not change after the first upload.
        applicationId = "dev.perinidev.prisma_pour"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Direct GitHub download only; keep the Play bundle universal.
        if (System.getenv("PRISMA_ARM64_ONLY") == "1") {
            ndk {
                abiFilters.clear()
                abiFilters.add("arm64-v8a")
            }
        }
    }

    signingConfigs {
        create("upload") {
            storeFile = System.getenv("PRISMA_UPLOAD_KEYSTORE_PATH")?.let { file(it) }
            storePassword = System.getenv("PRISMA_UPLOAD_STORE_PASSWORD")
            keyAlias = "upload"
            keyPassword = System.getenv("PRISMA_UPLOAD_KEY_PASSWORD")
        }
    }
    buildTypes {
        release {
            // Never fall back to a debug key for an uploaded Play bundle.
            signingConfig = signingConfigs.getByName("upload")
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
