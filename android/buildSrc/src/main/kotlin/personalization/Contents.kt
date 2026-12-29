package personalization

import java.io.File
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException

private val PERSONAL_FILES = listOf("app.json", "calculator.json", "icon.png", "messages.json", "game.json")
private val OTHER_NAMES = setOf(
    "images", "gifs", "audio", "README.md",
    "app.example.json", "calculator.example.json", "messages.example.json", "game.example.json",
)
private val IMAGES = listOf("jpg", "jpeg", "png", "webp", "gif", "bmp")
private val GIFS = listOf("gif", "webp")
private val RECENT_PHONES_ONLY = listOf("heic", "heif", "avif")
private val ICON_NAME = Regex("ic(o|ô|o\u0302)n", RegexOption.IGNORE_CASE)

/** Conseil pour un nom comme « icon.png.jpg », qui s'affiche « icon.png ». */
internal const val HIDDEN_EXTENSIONS =
    "Windows cache la fin des noms : dans l'Explorateur, activez Affichage, Afficher, Extensions de noms de fichiers"

/** Côté de la plus grande icône produite, en pixels. */
private const val SHARP_ICON_SIDE = 432

/** Au-delà, l'icône alourdit l'app pour rien : elle y est aussi embarquée telle quelle. */
private const val HEAVY_ICON = 2_000_000L

/** Vérifie tout ce que la personne a déposé dans [root], `assets/personalization`. */
internal fun checkContents(root: File, report: Report) {
    readJson(root, "app", report, ::readIdentity)
    readJson(root, "calculator", report, ::checkCalculator)
    val hasMessage = readJson(root, "messages", report) { json, place ->
        checkMessages(json, root.namesIn("audio"), place)
    }
    val hasGame = readJson(root, "game", report, ::checkGame)
    checkNames(root, report)
    root.resolve("icon.png").takeIf(File::isFile)?.let { checkIcon(it, report) }
    val hasPicture = checkFormats(root, "images", IMAGES, report) or checkFormats(root, "gifs", GIFS, report)
    checkFormats(root, "audio", SOUNDS, report)
    if (hasMessage == false && hasGame != true && !hasPicture) {
        report.warnings += "messages.json : la touche cœur n'aura rien à montrer. " +
            "Ajoutez un message sans « when », une photo ou le jeu"
    }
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

/** Repère un fichier mal nommé, que l'app remplacerait sans rien dire par un exemple, ou qui n'est pas à sa place. */
private fun checkNames(root: File, report: Report) {
    val present = root.namesIn(".")
    val missing = PERSONAL_FILES - present.toSet()
    for (name in present - PERSONAL_FILES.toSet() - OTHER_NAMES) {
        val extension = name.substringAfterLast('.', "").lowercase()
        val intended = intendedName(name, extension, missing)
        when {
            root.resolve(name).isDirectory ->
                report.warnings += "$name/ : ce dossier est ignoré. Déposez vos fichiers dans images/, gifs/ ou audio/"
            intended != null -> {
                val hasHiddenEnd = name.length > intended.length && name.startsWith(intended, ignoreCase = true)
                val help = if (hasHiddenEnd) ". $HIDDEN_EXTENSIONS" else ""
                report.errors += "$name : renommez ce fichier en $intended, sinon l'app l'ignorera$help"
            }
            extension in IMAGES + RECENT_PHONES_ONLY ->
                report.warnings += "$name : pour que l'app montre cette image, déposez-la dans images/ ou gifs/"
            extension in SOUNDS -> report.warnings += "$name : pour que l'app trouve ce son, déposez-le dans audio/"
            else -> report.warnings += "$name : ce fichier ne sert à rien ici, mais il sera embarqué dans l'app"
        }
    }
}

/** Nom que [name] devait sans doute porter, parmi ceux qui manquent. */
private fun intendedName(name: String, extension: String, missing: List<String>): String? {
    val texts = missing - "icon.png"
    return missing.find { name.startsWith(it, ignoreCase = true) } ?: when (extension) {
        in IMAGES, in RECENT_PHONES_ONLY -> missing.find { it == "icon.png" && ICON_NAME.matchesAt(name, 0) }
        "json" -> texts.find { isCopyOf(name, it) } ?: closest(name, texts)
        "txt", "" -> closest(name, texts, typos = 1)
        else -> null
    }
}

/** Vrai pour « messages - Copie.json », « messages.example copie.json » ou « messages (1).json ». */
private fun isCopyOf(name: String, expected: String): Boolean {
    val stem = expected.substringBefore('.')
    return name.startsWith(stem, ignoreCase = true) && !name[stem.length].isLetterOrDigit()
}

private fun checkIcon(file: File, report: Report) {
    try {
        val (width, height) = artworkSize(file)
        if (minOf(width, height) < SHARP_ICON_SIDE) {
            report.warnings += "icon.png : avec $width × $height pixels, l'icône sera floue. Visez 1024 × 1024"
        }
        if (file.length() > HEAVY_ICON) {
            val weight = file.length() / 1_000_000
            report.warnings += "icon.png : ses $weight Mo alourdiront l'app pour rien. 1024 × 1024 pixels suffisent"
        }
    } catch (error: ArtworkException) {
        report.errors += "icon.png : ${error.message}"
    }
}

/** Signale les fichiers que l'app ignorera. Rend vrai s'il en reste au moins un. */
private fun checkFormats(root: File, folder: String, formats: List<String>, report: Report): Boolean {
    val files = root.namesIn(folder).map { root.resolve("$folder/$it") }
    val (readable, ignored) = files.partition { it.isFile && it.extension.lowercase() in formats }
    for (file in ignored) {
        report.warnings += "$folder/${file.name} : " + when {
            file.isDirectory -> "les sous-dossiers sont ignorés, déposez les fichiers directement dans $folder/"
            folder == "images" && file.extension.lowercase() in RECENT_PHONES_ONLY ->
                "tous les téléphones ne savent pas lire ce format, mieux vaut convertir l'image en .jpg"
            else -> "format non pris en charge, l'app l'ignorera. Formats possibles : ${formats.joinToString { ".$it" }}"
        }
    }
    return readable.isNotEmpty()
}

/** Noms des fichiers d'un dossier, sans ceux que le système y ajoute. */
private fun File.namesIn(folder: String): List<String> =
    resolve(folder).list().orEmpty().filterNot { it.startsWith(".") || it in listOf("Thumbs.db", "desktop.ini") }.sorted()
