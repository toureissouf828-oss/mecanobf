plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "bf.mecanobf"
    // compileSdk et targetSdk fixés explicitement à 36 : les dépendances
    // (geolocator_android, image_picker_android, objectbox, etc.)
    // exigent de compiler contre les API 36 au minimum (checkDebugAarMetadata
    // du run n°6 : « compiled against android-35 » refusé).
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // Run n°11 : le lint d'AGP 9 plante sur Java 17 (voir build.gradle.kts
    // racine) — on désactive les contrôles lint de la release.
    lint {
        checkReleaseBuilds = false
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "bf.mecanobf"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        // Run n°12 (2026-12-21) : la release a échoué par manque de place
        // disque sur le runner (« No space left on device ») — le build
        // debug + la release en 3 ABI (--split-per-abi : arm64, armeabi-v7a,
        // x86_64) + R8 dépassent le disque du runner. Le workflow ne
        // publie que l'APK arm64 : on ne construit donc que cette ABI,
        // ce qui supprime les deux autres builds release (dont
        // l'extraction JNI x86_64 qui a échoué sur mergeReleaseNativeLibs).
        ndk {
            abiFilters += "arm64-v8a"
        }
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // Run n°12 (2026-12-21) : manque de place disque sur le runner
            // (« No space left on device ») — la tâche minifyReleaseWithR8
            // a échoué. On désactive R8 pour la release : l'APK est un peu
            // plus grosse, mais le build n'écrit plus les fichiers de
            // mapping R8 ni ses intermédiaires. L'analyse Dart
            // (flutter analyze) continue de tourner dans le workflow.
            isMinifyEnabled = false
            isShrinkResources = false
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
