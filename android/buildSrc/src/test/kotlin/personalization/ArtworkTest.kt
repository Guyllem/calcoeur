package personalization

import java.awt.Color
import java.awt.image.BufferedImage
import java.awt.image.BufferedImage.TYPE_BYTE_GRAY
import java.awt.image.BufferedImage.TYPE_INT_ARGB
import java.awt.image.BufferedImage.TYPE_INT_RGB
import java.io.ByteArrayOutputStream
import java.io.File
import javax.imageio.ImageIO
import kotlin.math.abs
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ArtworkTest {
    private val file = File.createTempFile("icon", ".png")

    @AfterTest
    fun cleanUp() {
        file.delete()
    }

    @Test
    fun `recadre une photo au centre, meme si c'est un JPEG nomme png`() {
        val photo = image(900, 300, TYPE_INT_RGB) {
            color = Color.RED
            fillRect(0, 0, 900, 300)
            color = Color.BLUE
            fillRect(300, 0, 300, 300)
        }
        file.writeBytes(photo.encoded("jpg"))

        val artwork = readArtwork(file)

        assertTrue(artwork.isPhoto)
        assertEquals(300, artwork.square.width)
        assertEquals(300, artwork.square.height)
        for (x in listOf(8, 150, 291)) assertClose(Color.BLUE, artwork.square.getRGB(x, 150))
    }

    @Test
    fun `redresse une photo que le telephone a enregistree couchee`() {
        val lying = image(400, 200, TYPE_INT_RGB) {
            color = Color.GREEN
            fillRect(0, 0, 200, 200)
            color = Color.RED
            fillRect(200, 0, 200, 200)
        }
        file.writeBytes(lying.encoded("jpg").withExif(exif(orientation = 6)))

        val upright = readArtwork(file).square

        assertClose(Color.GREEN, upright.getRGB(100, 20))
        assertClose(Color.RED, upright.getRGB(100, 180))
    }

    @Test
    fun `lit une photo dont les informations sont abimees`() {
        val photo = image(100, 100, TYPE_INT_RGB) {}.encoded("jpg")
        val damaged = exif(orientation = 6).apply { fill(0x7F, fromIndex = 10) }

        for (exif in listOf(damaged, damaged.copyOf(12))) {
            file.writeBytes(photo.withExif(exif))
            assertTrue(readArtwork(file).isPhoto)
        }
    }

    @Test
    fun `garde les nuances d'une photo en noir et blanc`() {
        val gray = image(300, 300, TYPE_BYTE_GRAY) {}
        for (y in 0 until 300) for (x in 0 until 300) gray.raster.setSample(x, y, 0, 100)
        file.writeBytes(gray.encoded("jpg"))

        assertClose(Color(100, 100, 100), readArtwork(file).square.getRGB(150, 150))
    }

    @Test
    fun `reduit une image immense sans faire scintiller les details`() {
        val fineGrid = BufferedImage(4000, 3000, TYPE_INT_RGB)
        for (y in 0 until 3000) for (x in 0 until 4000) if ((x + y) % 2 == 0) fineGrid.setRGB(x, y, 0xFFFFFF)
        file.writeBytes(fineGrid.encoded("png"))

        val square = readArtwork(file).square

        assertTrue(square.width in 512..1024, "${square.width}")
        for (x in 1 until square.width - 1) assertClose(Color.GRAY, square.getRGB(x, square.height / 2))
    }

    @Test
    fun `cadre un logo sur le cercle de ses pixels visibles`() {
        val logo = image(1000, 800, TYPE_INT_ARGB) {
            color = Color.RED
            fillRect(700, 100, 60, 80)
        }
        file.writeBytes(logo.encoded("png"))

        val artwork = readArtwork(file)

        assertFalse(artwork.isPhoto)
        assertEquals(100.0, artwork.square.width.toDouble(), 4.0)
        val visible = artwork.square.visiblePixels()
        assertEquals(20.0, visible.minOf { it.first }.toDouble(), 2.0)
        assertEquals(10.0, visible.minOf { it.second }.toDouble(), 2.0)
    }

    @Test
    fun `traite comme une photo une image dont quelques pixels seulement sont transparents`() {
        val photo = image(200, 200, TYPE_INT_ARGB) {
            color = Color.RED
            fillRect(0, 0, 199, 200)
        }
        file.writeBytes(photo.encoded("png"))

        assertTrue(readArtwork(file).isPhoto)
    }

    @Test
    fun `explique pourquoi une image est inutilisable`() {
        assertUnreadable("WebP", "RIFF\u0000\u0000\u0000\u0000WEBPVP8 ".toByteArray(Charsets.ISO_8859_1))
        assertUnreadable("HEIC", "\u0000\u0000\u0000\u0018ftypheic".toByteArray(Charsets.ISO_8859_1))
        assertUnreadable("PNG", "bonjour".toByteArray())
        assertUnreadable("PNG", ByteArray(0))
        assertUnreadable("transparente", image(50, 50, TYPE_INT_ARGB) {}.encoded("png"))
    }

    private fun assertUnreadable(expected: String, content: ByteArray) {
        file.writeBytes(content)
        assertContains(assertFailsWith<ArtworkException> { readArtwork(file) }.message!!, expected)
    }

    private fun assertClose(expected: Color, actual: Int) {
        val color = Color(actual)
        val gap = maxOf(
            abs(color.red - expected.red),
            abs(color.green - expected.green),
            abs(color.blue - expected.blue),
        )
        assertTrue(gap <= 3, "$expected attendu, $color obtenu")
    }

    private fun BufferedImage.encoded(format: String): ByteArray =
        ByteArrayOutputStream().also { ImageIO.write(this, format, it) }.toByteArray()

    /** Informations Exif réduites à l'[orientation] de l'image. */
    private fun exif(orientation: Int): ByteArray =
        "Exif\u0000\u0000MM\u0000\u002A\u0000\u0000\u0000\u0008".toByteArray(Charsets.ISO_8859_1) +
            byteArrayOf(0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation.toByte(), 0, 0, 0, 0, 0, 0)

    /** Ajoute à un JPEG un segment [exif], comme le fait un appareil photo. */
    private fun ByteArray.withExif(exif: ByteArray): ByteArray {
        val header = byteArrayOf(0xFF.toByte(), 0xE1.toByte(), 0, (exif.size + 2).toByte())
        return copyOfRange(0, 2) + header + exif + copyOfRange(2, size)
    }
}
