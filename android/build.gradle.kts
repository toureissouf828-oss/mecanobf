// Fichier fusionné (2026-12-21) : le code de Claude Sonnet 5.5 ci-dessous
// est INTACT, rien n'a été modifié dedans. On a seulement AJOUTÉ les deux
// correctifs qui ont fait leurs preuves :
//  1. le bloc `run {}` (run n°10) : réécrit compileSdk 31 -> 36 dans le
//     build.gradle du plugin objectbox, dans le cache pub — c'est lui qui
//     a fait réussir la compilation de débogage du run n°11.
//  2. le bloc lintVital (run n°11) : désactive les contrôles lint de la
//     release, qui plantent sur Java 17 (AGP 9).
// À utiliser UNIQUEMENT si le run n°12 échoue : copier ce fichier sur
// android/build.gradle.kts puis pousser (run n°13).

// Run n°10 (2026-12-21) : le correctif afterEvaluate ci-dessous n'a PAS
// corrigé `:objectbox_flutter_libs:checkDebugAarMetadata` (« compiled
// against android-31 », 20 problèmes). Cause : le module fige
// « compileSdkVersion 31 » dans son propre build.gradle (cache pub) et
// applique le plugin Android via son propre buildscript (AGP 7.1.2),
// tandis qu'AGP 9 a supprimé BaseExtension/setCompileSdk — la réflexion
// ne trouve plus le setter et l'erreur est avalée silencieusement.
// Correctif appliqué ici : on réécrit compileSdk 31 -> 36 directement
// dans le build.gradle du plugin, dans le cache pub. Ce code s'exécute
// pendant l'évaluation du projet racine, donc AVANT l'évaluation du
// module : le module est ensuite lu avec compileSdk 36. Idempotent
// (ne réécrit que si « compileSdkVersion 31 » est présent).
// (Une étape équivalente dans le workflow aurait été plus propre, mais
// l'application GitHub n'a pas la permission d'écrire les fichiers
// .github/workflows — 403 « Resource not accessible by integration ».)
run {
    val objectboxDir =
        java.io.File(System.getProperty("user.home"), ".pub-cache/hosted/pub.dev")
            .listFiles()
            ?.firstOrNull { it.isDirectory && it.name.startsWith("objectbox_flutter_libs-") }
    val objectboxGradle = objectboxDir?.let { java.io.File(it, "android/build.gradle") }
    if (objectboxGradle != null && objectboxGradle.isFile) {
        val text = objectboxGradle.readText()
        if (text.contains("compileSdkVersion 31")) {
            objectboxGradle.writeText(text.replace("compileSdkVersion 31", "compileSdkVersion 36"))
            logger.lifecycle("MécanoBF : compileSdk du plugin objectbox_flutter_libs corrigé à 36 (${objectboxGradle.path})")
        }
    }
}

// Run n°11 (2026-12-21) : la compilation de débogage passe, mais la
// release échoue sur `:image_picker_android:lintVitalAnalyzeRelease` —
// plantage interne de lint (AGP 9) : `NoSuchMethodError: List.removeLast()`
// dans JavaDocParser (détecteur CommentDetector). `List.removeLast()` est
// une API Java 21, alors que le workflow compile avec Java 17 : le lint
// d'AGP 9 ne peut pas tourner ici. La vraie correction serait Java 21
// dans le workflow, mais l'application GitHub ne peut pas écrire les
// fichiers .github/workflows (403). On désactive donc les contrôles lint
// « vitaux » de la release dans tous les modules (l'analyse Dart
// `flutter analyze` continue de tourner dans le workflow).
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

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

// Relève à 36 le compileSdk des plugins Android trop anciens
// (objectbox_flutter_libs 4.3.1 fige 31 dans son propre build.gradle).
// afterEvaluate passe après le build.gradle du module, mais avant qu'AGP
// lise la valeur. Ce bloc DOIT rester avant evaluationDependsOn(":app").
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.getByName("android").withGroovyBuilder {
                val actuel = this.getProperty("compileSdk") as Int?
                if (actuel == null || actuel < 36) {
                    this.setProperty("compileSdk", 36)
                    logger.lifecycle("MécanoBF : ${project.name} compileSdk $actuel -> 36")
                }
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
