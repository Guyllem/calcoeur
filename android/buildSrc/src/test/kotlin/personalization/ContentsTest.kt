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
    fun `explique un fichier qui n'est pas en UTF-8 et tolere une marque d'ordre`() {
        root.resolve("messages.json").writeText("""[ { "text": "été" } ]""", Charsets.ISO_8859_1)
        write("game.json", "\uFEFF{ \"enabled\": false }")
        check()

        report.errors.assertOnly("messages.json", "UTF-8")
    }

    @Test
    fun `cherche les sons sans tolerer une difference de casse`() {
        write("audio/VALSE.mp3")
        write("messages.json", """[ { "text": "a", "audio": "Valse.mp3" }, { "text": "b", "audio": "VALSE.mp3" } ]""")
        check()

        report.errors.assertOnly("message 1", "« VALSE.mp3 »")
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
    fun `repere un fichier mal nomme`() {
        write("messages.json.txt")
        check()
        report.errors.assertOnly("messages.json.txt", "messages.json")

        report.errors.clear()
        write("messages.json", "[]")
        check()
        assertEquals(emptyList(), report.errors)
        assertContains(report.warnings.single(), "messages.json.txt")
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
