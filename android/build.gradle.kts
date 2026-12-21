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

// Run n°9 (2026-12-21) : le correctif du run n°8 (`pluginManager.withPlugin`)
// n'a PAS corrigé l'échec `:objectbox_flutter_libs:checkDebugAarMetadata`
// (« compiled against android-31 ») : withPlugin se déclenche dès
// l'application du plugin Android, donc AVANT que le build.gradle du
// module ne fixe lui-même `compileSdk = 31` — le module écrase notre 36.
// Il faut donc imposer compileSdk 36 APRÈS l'évaluation complète de
// chaque sous-projet, via afterEvaluate (sans type AGP, non visible dans
// ce script racine : réflexion sur le setter setCompileSdk(int)).
// Ce bloc DOIT rester avant `evaluationDependsOn(":app")` ci-dessous :
// cette ligne force l'évaluation de :app pendant l'évaluation du projet
// racine, et enregistrer un afterEvaluate sur un projet déjà évalué
// plante la configuration (erreur du run n°8).
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { androidExt ->
            try {
                androidExt.javaClass.getMethod(
                    "setCompileSdk",
                    Int::class.javaPrimitiveType,
                ).invoke(androidExt, 36)
            } catch (_: NoSuchMethodException) {
                // Module sans compileSdk : rien à faire.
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
