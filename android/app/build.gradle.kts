import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase config. Without it the app still builds and opens in demo mode.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// App signing key: one fixed key so the SHA-1/SHA-256 registered in Firebase never changes.
// Locally: android/key.properties (see README). On GitHub: repository secrets (see .github/workflows).
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) FileInputStream(f).use { load(it) }
}
val keystorePath: String? = System.getenv("BINGO_KEYSTORE") ?: keyProps.getProperty("storeFile")?.let { rootProject.file(it).path }
val hasKey = keystorePath != null && file(keystorePath).exists()

android {
    namespace = "app.bingo.recycle"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.bingo.recycle"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 23 // Firebase needs 23+
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasKey) {
            create("bingo") {
                storeFile = file(keystorePath!!)
                storePassword = System.getenv("BINGO_KEYSTORE_PASSWORD") ?: keyProps.getProperty("storePassword")
                keyAlias = System.getenv("BINGO_KEY_ALIAS") ?: keyProps.getProperty("keyAlias") ?: "bingo"
                keyPassword = System.getenv("BINGO_KEY_PASSWORD") ?: keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            if (hasKey) signingConfig = signingConfigs.getByName("bingo")
        }
        release {
            signingConfig = if (hasKey) signingConfigs.getByName("bingo") else signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
