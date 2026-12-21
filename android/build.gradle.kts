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

// Run n°7 (2026-12-21) : la tâche :objectbox_flutter_libs:checkDebugAarMetadata
// échoue parce que le module objectbox_flutter_libs 4.3.1 (dépendance
// transitive de flutter_map_tile_caching) fixe compileSdkVersion 31 dans
// son propre build.gradle, alors que ses dépendances AndroidX exigent
// compileSdk 34/35. Le compileSdk = 36 de l'application ne s'applique
// pas aux modules des plugins : on l'impose ici à chaque sous-projet
// Android (bibliothèque ou application), après son évaluation.
// Sans type AGP (non visible dans ce script racine), on passe par
// réflexion sur le setter setCompileSdk(int) de l'extension « android ».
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
