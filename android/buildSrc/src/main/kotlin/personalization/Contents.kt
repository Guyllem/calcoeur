package personalization

import java.io.File
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException

private val PERSONAL_FILES = listOf("app.json", "icon.png", "messages.json", "game.json")
private val OTHER_NAMES = setOf(
    "images", "gifs", "audio", "README.md", "app.example.json", "messages.example.json", "game.example.json",
)
private val IMAGES = listOf("jpg", "jpeg", "png", "webp", "gif", "bmp")
private val GIFS = listOf("gif", "webp")
private val SOUNDS = listOf("mp3", "m4a", "aac", "ogg", "opus", "wav", "flac", "amr", "3gp", "mp4")
private val RECENT_PHONES_ONLY = listOf("heic", "heif", "avif")

/** Côté de la plus grande icône produite, en pixels. */
private const val SHARP_ICON_SIDE = 432

/** Vérifie tout ce que la personne a déposé dans [root], `assets/personalization`. */
internal fun checkContents(root: File, report: Report) {
    readJson(root, "app", report, ::readIdentity)
    readJson(root, "messages", report) { json, place -> checkMessages(json, root.namesIn("audio"), place) }
    readJson(root, "game", report, ::checkGame)
    checkNames(root, report)
    root.resolve("icon.png").takeIf(File::isFile)?.let { checkIcon(it, report) }
    checkFormats(root, "images", IMAGES, report)
    checkFormats(root, "gifs", GIFS, report)
    checkFormats(root, "audio", SOUNDS, report)
}

/** Lit `[name].json` ou, à défaut, son exemple. Rend `null` s'il n'y a rien de lisible. */
internal fun <T> readJson(root: File, name: String, report: Report, read: (JsonValue, Place) -> T): T? {
    val file = listOf("$name.json", "$name.example.json").firstOrNull(root.list().orEmpty()::contains) ?: return null
    return try {
        val source = Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(root.resolve(file).readBytes()))
        read(parseJson(source.toString().removePrefix("\uFEFF")), Place(file, report))
    } catch (_: CharacterCodingException) {
        report.errors += "$file : ce fichier doit être enregistré en UTF-8 (Bloc-notes : Enregistrer sous, Encodage)"
        null
    } catch (error: JsonSyntaxException) {
        report.errors += "$file, ligne ${error.line} : ${error.problem}"
        null
    }
}

/** Repère un fichier mal nommé, que l'app remplacerait sans rien dire par un exemple. */
private fun checkNames(root: File, report: Report) {
    val present = root.namesIn(".")
    val missing = PERSONAL_FILES - present.toSet()
    for (name in present - PERSONAL_FILES.toSet() - OTHER_NAMES) {
        val intended = closest(name.removeSuffix(".txt"), missing)
        if (intended != null) {
            report.errors += "$name : renommez ce fichier en $intended, sinon l'app l'ignorera"
        } else {
            report.warnings += "$name : ce fichier ne sert à rien ici, mais il sera embarqué dans l'app"
        }
    }
}

private fun checkIcon(file: File, report: Report) {
    try {
        val (width, height) = artworkSize(file)
        if (minOf(width, height) < SHARP_ICON_SIDE) {
            report.warnings += "icon.png : avec $width × $height pixels, l'icône sera floue. Visez 1024 × 1024"
        }
    } catch (error: ArtworkException) {
        report.errors += "icon.png : ${error.message}"
    }
}

private fun checkFormats(root: File, folder: String, formats: List<String>, report: Report) {
    for (name in root.namesIn(folder)) {
        val file = root.resolve("$folder/$name")
        val extension = file.extension.lowercase()
        if (file.isFile && extension in formats) continue
        report.warnings += "$folder/$name : " + when {
            file.isDirectory -> "les sous-dossiers sont ignorés, déposez les fichiers directement dans $folder/"
            folder == "images" && extension in RECENT_PHONES_ONLY ->
                "tous les téléphones ne savent pas lire ce format, mieux vaut convertir l'image en .jpg"
            else -> "format non pris en charge, l'app l'ignorera. Formats possibles : ${formats.joinToString { ".$it" }}"
        }
    }
}

/** Noms exacts des fichiers d'un dossier : Android distingue les majuscules, pas Windows. */
private fun File.namesIn(folder: String): List<String> =
    resolve(folder).list().orEmpty().filterNot { it.startsWith(".") || it in listOf("Thumbs.db", "desktop.ini") }.sorted()
