package personalization

import com.android.build.api.variant.ApplicationAndroidComponentsExtension
import org.gradle.api.Plugin
import org.gradle.api.Project
import org.gradle.kotlin.dsl.configure
import org.gradle.kotlin.dsl.register

/**
 * Donne à l'app le nom, l'identité et l'icône déposés dans `assets/personalization`.
 *
 * Les contenus sont vérifiés avant toute autre tâche : sans cela, une virgule
 * oubliée n'arrêterait la construction qu'après plusieurs minutes.
 */
class PersonalizationPlugin : Plugin<Project> {
    override fun apply(project: Project) {
        val assets = project.rootProject.layout.projectDirectory.dir("../assets")
        val folder = assets.dir("personalization")
        val identity = readJson(folder.asFile, "app", Report(), ::readIdentity) ?: AppIdentity()
        project.extensions.add("personalization", PersonalizationExtension(identity.applicationId))

        val check = project.tasks.register<CheckPersonalization>("checkPersonalization") {
            this.folder.set(folder)
        }
        val generate = project.tasks.register<GenerateAppResources>("generateAppResources") {
            appName.set(identity.name)
            icon.set(listOf(folder.file("icon.png"), assets.file("brand/icon.png")).first { it.asFile.isFile })
            resources.set(project.layout.buildDirectory.dir("generated/personalization/res"))
        }
        project.tasks.configureEach { if (name != check.name) mustRunAfter(check) }

        project.extensions.configure<ApplicationAndroidComponentsExtension> {
            onVariants { variant ->
                variant.lifecycleTasks.registerPreBuild(check, generate)
                variant.sources.res?.addGeneratedSourceDirectory(generate, GenerateAppResources::resources)
            }
        }
    }
}

/** Ce que le script de l'app a besoin de savoir dès sa lecture. */
class PersonalizationExtension internal constructor(val applicationId: String)
