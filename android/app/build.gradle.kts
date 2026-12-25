import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import personalization.ReleaseKey

plugins {
    id("com.android.application")
    // Flutter doit venir après Android.
    id("dev.flutter.flutter-gradle-plugin")
    id("calcoeur.personalization")
}

val releaseKey = ReleaseKey.from(rootProject.file("key.properties"))

android {
    namespace = "io.github.guyllem.calcoeur"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = personalization.applicationId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                storeFile = releaseKey.storeFile
                storePassword = releaseKey.storePassword
                keyAlias = releaseKey.alias
                keyPassword = releaseKey.keyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

androidComponents {
    // Hors des émulateurs, aucun téléphone n'a de processeur Intel : l'app à offrir pèse ainsi un quart de moins.
    val isForEmulator = findProperty("target-platform") == "android-x64"
    onVariants(selector().withBuildType("release")) { variant ->
        if (!isForEmulator) variant.packaging.jniLibs.excludes.add("**/x86_64/*.so")
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

tasks.configureEach {
    if (name == "assembleRelease") doLast { logger.quiet(ReleaseKey.describe(releaseKey)) }
}
