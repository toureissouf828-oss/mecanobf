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
subprojects {
    project.evaluationDependsOn(":app")
}

// Run n°8 (2026-12-21) : le bloc afterEvaluate précédent plantait la
// configuration du projet (« Cannot run Project.afterEvaluate(Action)
// when the project is already evaluated », build.gradle.kts ligne 32) :
// la ligne `project.evaluationDependsOn(":app")` ci-dessus force
// l'évaluation de :app pendant l'évaluation du projet racine, donc
// avant l'enregistrement du callback afterEvaluate. On impose donc
// compileSdk 36 dès l'application du plugin Android, pendant
// l'évaluation du sous-projet, via withPlugin (pas de afterEvaluate).
// Sans type AGP (non visible dans ce script racine), on passe par
// réflexion sur le setter setCompileSdk(int) de l'extension « android ».
subprojects {
    pluginManager.withPlugin("com.android.library") {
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
    pluginManager.withPlugin("com.android.application") {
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
