package personalization

import java.awt.Color
import java.awt.image.BufferedImage
import java.awt.image.BufferedImage.TYPE_INT_ARGB
import java.awt.image.BufferedImage.TYPE_INT_RGB
import kotlin.math.hypot
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals
import kotlin.test.assertTrue

class IconRendererTest {
    private val logo = IconRenderer(
        Artwork(
            image(400, 400, TYPE_INT_ARGB) {
                color = Color.RED
                fillOval(0, 0, 400, 400)
            },
            isPhoto = false,
        ),
    )

    private val photo = IconRenderer(
        Artwork(
            BufferedImage(288, 288, TYPE_INT_RGB).apply {
                for (y in 0 until 288) for (x in 0 until 288) setRGB(x, y, Color(x % 256, y % 256, 100).rgb)
            },
            isPhoto = true,
        ),
    )

    @Test
    fun `un logo remplit presque le cercle que tous les masques laissent voir`() {
        for (scale in listOf(1.0, 1.5, 4.0)) {
            val foreground = logo.foreground(scale)
            val center = foreground.width / 2.0
            val radius = foreground.visiblePixels().maxOf { (x, y) -> hypot(x + 0.5 - center, y + 0.5 - center) } / scale

            assertEquals(108 * scale, foreground.width.toDouble())
            assertTrue(radius in 28.0..33.0, "$radius dp à $scale")
        }
    }

    @Test
    fun `l'icone a theme garde la silhouette et les details du logo`() {
        val badge = IconRenderer(
            Artwork(
                image(400, 400, TYPE_INT_ARGB) {
                    fillOval(0, 0, 400, 400)
                    color = Color.BLACK
                    fillOval(150, 150, 100, 100)
                },
                isPhoto = false,
            ),
        )
        val icon = badge.monochrome(1.0)

        assertEquals(0, icon.getRGB(5, 5) ushr 24)
        assertEquals(255, icon.getRGB(54, 30) ushr 24)
        assertTrue(icon.getRGB(54, 54) ushr 24 in 40..120)
        assertEquals(255, logo.monochrome(1.0).getRGB(54, 54) ushr 24)
    }

    @Test
    fun `une photo couvre la fenetre visible et deborde par son reflet`() {
        val foreground = photo.foreground(4.0)
        val margin = 18 * 4

        for (offset in 0 until margin) {
            assertEquals(foreground.getRGB(margin + offset, 200), foreground.getRGB(margin - 1 - offset, 200))
            assertEquals(foreground.getRGB(200, 431 - margin - offset), foreground.getRGB(200, 432 - margin + offset))
        }
        assertEquals(Color(0, 0, 100).rgb, foreground.getRGB(margin, margin))
        assertEquals(Color(287 % 256, 287 % 256, 100).rgb, foreground.getRGB(margin + 287, margin + 287))
    }

    @Test
    fun `une photo unie ne laisse voir aucune couture`() {
        val plain = IconRenderer(Artwork(image(500, 500, TYPE_INT_RGB) { fillRect(0, 0, 500, 500) }, isPhoto = true))

        for (scale in listOf(1.0, 1.5, 2.0, 3.0, 4.0)) {
            val foreground = plain.foreground(scale)
            for (y in 0 until foreground.height) for (x in 0 until foreground.width) {
                assertEquals(Color.WHITE.rgb, foreground.getRGB(x, y), "($x, $y) à $scale")
            }
        }
    }

    @Test
    fun `l'ecran de lancement decoupe la photo en cercle et garde le logo transparent`() {
        for (splash in listOf(photo.splash(1.0), logo.splash(1.0))) {
            val radius = splash.visiblePixels().maxOf { (x, y) -> hypot(x + 0.5 - 144, y + 0.5 - 144) }

            assertEquals(288, splash.width)
            assertTrue(radius in 60.0..96.0, "$radius dp")
        }
    }

    @Test
    fun `les icones d'Android 7 ont des coins transparents et un fond sous le logo`() {
        for (icon in listOf(logo.rounded(1.0), logo.round(1.0), photo.rounded(1.0), photo.round(1.0))) {
            assertEquals(48, icon.width)
            assertEquals(0, icon.getRGB(1, 1) ushr 24)
            assertEquals(255, icon.getRGB(24, 5) ushr 24)
        }
        assertNotEquals(0, photo.rounded(1.0).getRGB(6, 6) ushr 24)
        assertEquals(0, photo.round(1.0).getRGB(6, 6) ushr 24)
    }
}
