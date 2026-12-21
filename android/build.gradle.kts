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
