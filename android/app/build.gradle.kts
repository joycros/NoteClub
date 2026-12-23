plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.zencros.noteclub"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.zencros.noteclub"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Yayın imzası yalnız derleme makinesindeki ortam değişkenlerinden okunur.
    // Anahtar yoksa APK imzasız çıkar; hata ayıklama anahtarı asla kullanılmaz.
    val anahtarYolu: String? = System.getenv("NOTECLUB_KEYSTORE_PATH")
    signingConfigs {
        if (anahtarYolu != null) {
            create("yayin") {
                storeFile = file(anahtarYolu)
                storePassword = System.getenv("NOTECLUB_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("NOTECLUB_KEY_ALIAS")
                keyPassword = System.getenv("NOTECLUB_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (anahtarYolu != null) signingConfigs.getByName("yayin") else null
        }
    }
}

dependencies {
    // Zamanlı bildirimler eski Android'lerde bunu ister.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
