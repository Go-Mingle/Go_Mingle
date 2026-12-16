import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: CI passes the keystore through environment variables; a
// developer can use android/key.properties instead. Neither is committed.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
fun signingValue(env: String, key: String): String? =
    System.getenv(env) ?: keystoreProperties.getProperty(key)

android {
    namespace = "com.gomingle.customer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.gomingle.customer"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // One team key for every build (debug, CI, release), so the app keeps the
        // same SHA-1 everywhere: Google sign-in is registered against it once, and
        // a new APK installs over the old one. The app is shared as an APK within
        // the team, not published, so this key is not a secret. A store release
        // would use its own keystore through ANDROID_KEYSTORE_* (below).
        create("team") {
            storeFile = file("gomingle-team.p12")
            storeType = "pkcs12"
            storePassword = "gomingle-team"
            keyAlias = "gomingle"
            keyPassword = "gomingle-team"
        }
        getByName("debug") {
            storeFile = file("gomingle-team.p12")
            storeType = "pkcs12"
            storePassword = "gomingle-team"
            keyAlias = "gomingle"
            keyPassword = "gomingle-team"
        }
        val storePath = signingValue("ANDROID_KEYSTORE_PATH", "storeFile")
        if (storePath != null) {
            create("release") {
                storeFile = file(storePath)
                storePassword = signingValue("ANDROID_KEYSTORE_PASSWORD", "storePassword")
                keyAlias = signingValue("ANDROID_KEYSTORE_ALIAS", "keyAlias")
                keyPassword = signingValue("ANDROID_KEYSTORE_PRIVATE_KEY_PASSWORD", "keyPassword")
            }
        }
    }

    flavorDimensions += "default"
    productFlavors {
        create("production") {
            dimension = "default"
            manifestPlaceholders["appName"] = "GoMingle"
        }
        create("staging") {
            dimension = "default"
            applicationIdSuffix = ".stg"
            manifestPlaceholders["appName"] = "GoMingle STG"
        }
        create("development") {
            dimension = "default"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "GoMingle DEV"
        }
    }

    buildTypes {
        release {
            // The team key unless a release keystore is configured.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("team")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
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
