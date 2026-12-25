package personalization

import org.gradle.api.DefaultTask
import org.gradle.api.GradleException
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.file.RegularFileProperty
import org.gradle.api.provider.Property
import org.gradle.api.tasks.CacheableTask
import org.gradle.api.tasks.Input
import org.gradle.api.tasks.InputFile
import org.gradle.api.tasks.OutputDirectory
import org.gradle.api.tasks.PathSensitive
import org.gradle.api.tasks.PathSensitivity
import org.gradle.api.tasks.TaskAction

/** Produit le nom et les icônes de l'app hors des fichiers suivis par git. */
@CacheableTask
internal abstract class GenerateAppResources : DefaultTask() {
    @get:Input
    abstract val appName: Property<String>

    @get:InputFile
    @get:PathSensitive(PathSensitivity.NONE)
    abstract val icon: RegularFileProperty

    @get:OutputDirectory
    abstract val resources: DirectoryProperty

    @TaskAction
    fun generate() {
        val file = icon.get().asFile
        val artwork = try {
            readArtwork(file)
        } catch (error: ArtworkException) {
            throw GradleException("${file.name} : ${error.message}".forConsole())
        }
        writeAppResources(appName.get(), artwork, resources.get().asFile)
    }
}
