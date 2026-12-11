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

    // Selaraskan target JVM Java & Kotlin (17) untuk semua plugin Android (camera, tflite_flutter, dll.)
    // agar Gradle tidak gagal dengan "Inconsistent JVM Target Compatibility".
    // Callback didaftarkan setelah plugin Android diterapkan supaya override ini berada di urutan terakhir.
    project.plugins.withId("com.android.library") {
        project.afterEvaluate {
            project.tasks.withType<org.gradle.api.tasks.compile.JavaCompile>().configureEach {
                sourceCompatibility = JavaVersion.VERSION_17.toString()
                targetCompatibility = JavaVersion.VERSION_17.toString()
            }
            project.tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                compilerOptions {
                    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                }
            }
        }
    }

    // camera-core 1.5.3 mendeklarasikan androidx.concurrent:concurrent-futures pada runtime scope,
    // sehingga kelas androidx.concurrent.futures.CallbackToFutureAdapter tidak ada di compile classpath.
    if (project.name == "camera_android_camerax") {
        project.plugins.withId("com.android.library") {
            project.dependencies.add(
                "compileOnly",
                "androidx.concurrent:concurrent-futures:1.1.0",
            )
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
