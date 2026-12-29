package personalization

import java.awt.image.BufferedImage
import java.awt.image.BufferedImage.TYPE_INT_RGB
import java.io.File
import javax.imageio.ImageIO
import kotlin.io.path.createTempDirectory
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals

private const val MESSAGE = """[ { "text": "Coucou" } ]"""

class ContentsTest {
    private val root = createTempDirectory("personalization").toFile()
    private val report = Report()

    @AfterTest
    fun cleanUp() {
        root.deleteRecursively()
    }

    @Test
    fun `prefere le fichier personnel a l'exemple`() {
        write("messages.example.json", """[ { "texte": "exemple" } ]""")
        check()
        report.errors.assertOnly("messages.example.json")

        report.errors.clear()
        write("messages.json", """[ { "text": "à moi" } ]""")
        check()
        assertEquals(emptyList(), report.errors)
    }

    @Test
    fun `rassemble les erreurs de tous les fichiers`() {
        write("app.json", """{ "name": "" }""")
        write("messages.json", "[ { \"text\": \"a\", \"audio\": \"a.mp3\" }\n{} ]")
        write("game.json", """{ "enabled": true }""")
        check()

        assertEquals(listOf("app.json", "game.json", "messages.json"), report.errors.map { it.substringBefore(",") }.sorted())
        assertContains(report.errors.joinToString(), "messages.json, ligne 2 : il manque une virgule")
    }

    @Test
    fun `verifie le style et les touches`() {
        write("calculator.example.json", """{ "style": "velvet", "keys": [["sin", "cos"]] }""")
        check()
        assertEquals(emptyList(), report.errors + report.warnings)

        write("calculator.json", """{ "style": "neon" }""")
        check()
        report.errors.assertOnly("calculator.json, ligne 1", "« neon »")
    }

    @Test
    fun `explique un fichier qui n'est pas en UTF-8 et tolere une marque d'ordre`() {
        root.resolve("messages.json").writeText("""[ { "text": "été" } ]""", Charsets.ISO_8859_1)
        write("game.json", "\uFEFF{ \"enabled\": false }")
        check()

        report.errors.assertOnly("messages.json", "UTF-8")
    }

    @Test
    fun `cherche les sons dans leur dossier`() {
        write("audio/VALSE.mp3")
        write("messages.json", """[ { "text": "a", "audio": "tango.mp3" }, { "text": "b", "audio": "VALSE.mp3" } ]""")
        check()

        report.errors.assertOnly("message 1", "« tango.mp3 »")
    }

    @Test
    fun `avertit des medias que l'app ne lira pas`() {
        listOf("a.JPG", "b.png", "c.webp", ".gitkeep", "Thumbs.db").forEach { write("images/$it") }
        listOf("anime.gif", ".gitkeep").forEach { write("gifs/$it") }
        listOf("a.mp3", "b.m4a").forEach { write("audio/$it") }
        check()
        assertEquals(emptyList(), report.warnings)

        listOf("images/iphone.heic", "images/notes.pdf", "images/vacances/a.jpg", "gifs/photo.jpg", "audio/film.avi").forEach(::write)
        check()
        assertEquals(emptyList(), report.errors)
        assertEquals(
            listOf("audio/film.avi", "gifs/photo.jpg", "images/iphone.heic", "images/notes.pdf", "images/vacances"),
            report.warnings.map { it.substringBefore(" :") }.sorted(),
        )
    }

    @Test
    fun `repere un fichier mal nomme, meme quand Windows cache la fin du nom`() {
        val intended = mapOf(
            "messages.json.txt" to "messages.json",
            "messages.json.json" to "messages.json",
            "message.json" to "messages.json",
            "messages.txt" to "messages.json",
            "Messages.json" to "messages.json",
            "messages.example - Copie.json" to "messages.json",
            "messages - Copie (2).json" to "messages.json",
            "app.example copie.json" to "app.json",
            "game (1).json" to "game.json",
            "Game.json.txt" to "game.json",
            "calculator - Copie.json" to "calculator.json",
            "calculator.json.txt" to "calculator.json",
            "icon.png.jpg" to "icon.png",
            "icon.png.png" to "icon.png",
            "icon.jpg" to "icon.png",
            "Icône.webp" to "icon.png",
        )
        for ((name, expected) in intended) {
            write(name)
            check()
            report.errors.assertOnly("$name :", "renommez ce fichier en $expected")
            val hasHiddenEnd = name.length > expected.length && name.startsWith(expected, ignoreCase = true)
            assertEquals(hasHiddenEnd, "Extensions de noms de fichiers" in report.errors.single(), name)
            root.resolve(name).delete()
            report.errors.clear()
        }

        for (name in listOf("messagerie.json", "icon.json", "icon (1).json", "icon.txt")) {
            write(name)
            report.warnings.clear()
            check()
            assertEquals(emptyList(), report.errors)
            assertContains(report.warnings.single(), name)
            root.resolve(name).delete()
        }

        write("messages.json", MESSAGE)
        for (name in listOf("messages.json.txt", "messages - Copie.json")) {
            write(name)
            report.warnings.clear()
            check()
            assertEquals(emptyList(), report.errors)
            assertContains(report.warnings.single(), name)
            root.resolve(name).delete()
        }
    }

    @Test
    fun `avertit quand la touche coeur n'aurait rien a montrer`() {
        fun warnings(): List<String> {
            report.warnings.clear()
            check()
            assertEquals(emptyList(), report.errors)
            return report.warnings.toList()
        }

        write("game.json", """{ "enabled": false }""")
        for (messages in listOf("[]", """[ { "text": "Bien vu", "when": "1402" } ]""")) {
            write("messages.json", messages)
            assertContains(warnings().single(), "la touche cœur n'aura rien à montrer")
        }

        write("images/gare.jpg")
        assertEquals(emptyList(), warnings())
        root.resolve("images").deleteRecursively()
        write("gifs/danse.gif")
        assertEquals(emptyList(), warnings())
        root.resolve("gifs").deleteRecursively()
        write("messages.json", MESSAGE)
        assertEquals(emptyList(), warnings())
        write("messages.json", "[]")
        write("game.json", """{ "steps": [ { "id": "fin", "text": "Fin" } ] }""")
        assertEquals(emptyList(), warnings())
    }

    @Test
    fun `dit ou deposer ce qui n'est pas a sa place`() {
        val advice = mapOf(
            "gare.jpg" to "images/",
            "coin.jpg" to "images/",
            "map.png" to "images/",
            "chien.heic" to "images/",
            "valse.mp3" to "audio/",
            "page.txt" to "ne sert à rien ici",
            "photos/perdue.png" to "photos/ : ce dossier est ignoré",
        )
        for ((path, excerpt) in advice) {
            write(path)
            check()
            assertEquals(emptyList(), report.errors, path)
            assertContains(report.warnings.single(), excerpt)
            root.resolve(path.substringBefore("/")).deleteRecursively()
            report.warnings.clear()
        }
    }

    @Test
    fun `avertit d'une icone trop lourde`() {
        ImageIO.write(BufferedImage(600, 600, TYPE_INT_RGB), "png", root.resolve("icon.png"))
        root.resolve("icon.png").appendBytes(ByteArray(3_000_000))
        check()
        assertEquals(emptyList(), report.errors)
        assertContains(report.warnings.single(), "3 Mo")
    }

    @Test
    fun `verifie l'icone sans se fier a son extension`() {
        ImageIO.write(BufferedImage(600, 600, TYPE_INT_RGB), "jpg", root.resolve("icon.png"))
        check()
        assertEquals(emptyList(), report.errors + report.warnings)

        ImageIO.write(BufferedImage(64, 64, TYPE_INT_RGB), "png", root.resolve("icon.png"))
        check()
        assertContains(report.warnings.single(), "64 × 64")

        write("icon.png", "RIFF0000WEBPVP8 ")
        check()
        report.errors.assertOnly("icon.png", "WebP")
    }

    private fun check() = checkContents(root, report)

    private fun write(path: String) = write(path, "")

    private fun write(path: String, content: String) {
        File(root, path).apply { parentFile.mkdirs() }.writeText(content)
    }
}
