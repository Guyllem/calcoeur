package personalization

import org.gradle.api.DefaultTask
import org.gradle.api.GradleException
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.tasks.Internal
import org.gradle.api.tasks.TaskAction
import org.gradle.api.tasks.UntrackedTask

/** Arrête la construction, avant tout le reste, si un contenu personnel est inutilisable. */
@UntrackedTask(because = "la vérification est immédiate et ses avertissements doivent réapparaître à chaque construction")
internal abstract class CheckPersonalization : DefaultTask() {
    @get:Internal
    abstract val folder: DirectoryProperty

    @TaskAction
    fun check() {
        val report = Report()
        checkContents(folder.get().asFile, report)
        for (warning in report.warnings) logger.quiet("Attention, $warning".forConsole())
        if (report.errors.isNotEmpty()) {
            val problems = report.errors.joinToString("\n") { "- $it" }
            throw GradleException("À corriger dans assets/personalization :\n$problems".forConsole())
        }
    }
}
