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
        // Run n°13 (2026-12-21) : le bloc `ndk { abiFilters += "arm64-v8a" }`
        // ajouté au run n°12 a cassé la release : AGP refuse
        // « 'arm64-v8a' in ndk abiFilters cannot be present when splits
        // abi filters are set » — `flutter build apk --split-per-abi`
        // fait configurer les splits (armeabi-v7a, x86_64, arm64-v8a)
        // par le plugin Flutter. Le filtre arm64 se fait donc par les
        // splits (bloc `splits` ci-dessous), pas par abiFilters.
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Run n°14 (2026-12-21) : le filtre arm64 ne doit s'appliquer QUE
    // quand le build passe `--split-per-abi` (étape release du workflow).
    // Vérifié dans le code source du plugin Flutter 3.50.3
    // (FlutterPlugin.kt / FlutterPluginUtils.kt) :
    //  - AVEC `--split-per-abi`, le plugin configure les splits (3 ABI) ;
    //    ce bloc les réduit alors à arm64-v8a seule, et le workflow ne
    //    publie que app-arm64-v8a-release.apk.
    //  - SANS `--split-per-abi` (gradle wrapper, flutter analyze, build
    //    debug), le plugin configure `ndk.abiFilters` = les 3 ABI, et
    //    AGP refuse toute cohabitation abiFilters/splits : le bloc
    //    inconditionnel du run n°13 a donc cassé la configuration dès
    //    l'étape « Restaurer les fichiers » du run n°14, avant même le
    //    build. D'où le test sur la propriété `split-per-abi`, le même
    //    que celui du plugin (`shouldProjectSplitPerAbi`).
    // Sans ce filtre, le debug reste un APK unique (app-debug.apk), ce
    // que l'étape de publication du workflow attend.
    // Le plugin Flutter configure les splits pendant son apply() (avant
    // ce bloc) avec les 3 ABI cibles ; ce bloc s'exécute après et
    // remplace la liste par arm64-v8a seule. Le workflow ne publie que
    // l'APK arm64, et ça évite les deux autres builds release qui ont
    // saturé le disque du runner au run n°12.
    if (project.findProperty("split-per-abi")?.toString()?.toBoolean() == true) {
        splits {
            abi {
                isEnable = true
                reset()
                include("arm64-v8a")
                isUniversalApk = false
            }
        }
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
