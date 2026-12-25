package personalization

import java.awt.Color
import java.awt.image.BufferedImage
import java.awt.image.BufferedImage.TYPE_INT_ARGB
import java.awt.image.BufferedImage.TYPE_INT_RGB
import java.io.File
import javax.imageio.ImageIO
import javax.xml.parsers.DocumentBuilderFactory
import kotlin.io.path.createTempDirectory
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse

class AppResourcesTest {
    private val res = createTempDirectory("res").toFile()

    @AfterTest
    fun cleanUp() {
        res.deleteRecursively()
    }

    @Test
    fun `echappe les caracteres qui ont un sens pour Android`() {
        val names = mapOf(
            "Calcœur 💜" to "\"Calcœur 💜\"",
            "L'été, \"nous\"" to "\"L\\'été, \\\"nous\\\"\"",
            "@toi ?" to "\"@toi ?\"",
            "Léa & Tom <3 \\o/" to "\"Léa & Tom <3 \\\\o/\"",
            "100 % toi, 100 % moi" to "\"100 % toi, 100 % moi\"",
        )
        for ((name, expected) in names) {
            writeAppResources(name, logo, res)
            assertEquals(expected, appNameElement().textContent)
        }
        assertEquals("false", appNameElement().getAttribute("formatted"))
    }

    @Test
    fun `dessine chaque icone a toutes les densites`() {
        writeAppResources("Calcœur", logo, res)

        val sides = mapOf("mdpi" to 48, "hdpi" to 72, "xhdpi" to 96, "xxhdpi" to 144, "xxxhdpi" to 192)
        for ((density, side) in sides) {
            assertEquals(side, side("mipmap-$density/ic_launcher.png"))
            assertEquals(side, side("mipmap-$density/ic_launcher_round.png"))
            assertEquals(side * 108 / 48, side("mipmap-$density/ic_launcher_foreground.png"))
            assertEquals(side * 108 / 48, side("mipmap-$density/ic_launcher_monochrome.png"))
            assertEquals(side * 288 / 48, side("drawable-$density/splash_icon.png"))
        }
    }

    @Test
    fun `une photo n'a pas de calque a theme, meme apres un logo`() {
        writeAppResources("Calcœur", logo, res)
        for (icon in listOf("ic_launcher", "ic_launcher_round")) assertContains(adaptive(icon), "<monochrome")

        writeAppResources("Calcœur", Artwork(BufferedImage(300, 300, TYPE_INT_RGB), isPhoto = true), res)
        for (icon in listOf("ic_launcher", "ic_launcher_round")) assertFalse("monochrome" in adaptive(icon))
        assertFalse(res.walk().any { "monochrome" in it.name })
    }

    private val logo = Artwork(
        image(300, 300, TYPE_INT_ARGB) {
            color = Color.RED
            fillOval(0, 0, 300, 300)
        },
        isPhoto = false,
    )

    private fun appNameElement() = DocumentBuilderFactory.newInstance().newDocumentBuilder()
        .parse(res.resolve("values/strings.xml")).getElementsByTagName("string").item(0) as org.w3c.dom.Element

    private fun adaptive(name: String) = res.resolve("mipmap-anydpi-v26/$name.xml").readText()

    private fun side(path: String) = ImageIO.read(File(res, path)).also { assertEquals(it.width, it.height) }.width
}
