package personalization

import java.awt.AlphaComposite
import java.awt.Color
import java.awt.Shape
import java.awt.geom.Ellipse2D
import java.awt.geom.RoundRectangle2D
import java.awt.image.BufferedImage
import kotlin.math.roundToInt

/** Fond de l'icône et de l'écran de lancement, le même que `@color/night`. */
private val NIGHT = Color(0x150D19)

/** Mesures en dp d'une icône adaptative : le calque entier, ce qu'un masque peut montrer, et le cercle du logo. */
private const val LAYER = 108.0
private const val WINDOW = 72.0
private const val LOGO = 60.0

private const val LEGACY_ICON = 48.0
private const val LEGACY_ROUNDED = 40.0
private const val LEGACY_ROUND = 44.0

private const val SPLASH = 288.0
private const val SPLASH_CIRCLE = 176.0

/** Transparence du noir à côté du blanc dans l'icône à thème. */
private const val DETAIL_CONTRAST = 0.7

/** Dessine chaque forme de l'icône à partir d'[artwork], pour un écran de `scale` pixels par dp. */
internal class IconRenderer(private val artwork: Artwork) {
    /** Premier plan de l'icône adaptative. Une photo déborde de la fenêtre visible par son reflet. */
    fun foreground(scale: Double): BufferedImage =
        if (artwork.isPhoto) mirrored(px(LAYER, scale), px(WINDOW, scale)) else centered(px(LAYER, scale), px(LOGO, scale))

    /** Logo que le téléphone teinte quand les icônes suivent son thème : plus un détail est sombre, plus il s'efface. */
    fun monochrome(scale: Double): BufferedImage {
        val logo = foreground(scale)
        val pixels = logo.getRGB(0, 0, logo.width, logo.width, null, 0, logo.width).map { Color(it, true) }
        val brightest = pixels.filter { it.alpha == 255 }.maxOfOrNull(::luminance) ?: 1.0
        val tinted = pixels.map { Color(255, 255, 255, (it.alpha * opacity(brightest - luminance(it))).roundToInt()).rgb }
        return BufferedImage(logo.width, logo.width, BufferedImage.TYPE_INT_ARGB).apply {
            setRGB(0, 0, width, width, tinted.toIntArray(), 0, width)
        }
    }

    /** Icône carrée à coins arrondis pour Android 7. */
    fun rounded(scale: Double) = legacy(scale, LEGACY_ROUNDED) { inset, side ->
        RoundRectangle2D.Double(inset, inset, side, side, side * 0.4, side * 0.4)
    }

    /** Icône ronde pour Android 7. */
    fun round(scale: Double) = legacy(scale, LEGACY_ROUND, ::circle)

    /** Image de l'écran de lancement : la photo en médaillon, ou le logo seul. */
    fun splash(scale: Double): BufferedImage {
        val canvas = px(SPLASH, scale)
        val side = px(SPLASH_CIRCLE, scale)
        return if (artwork.isPhoto) cutOut(canvas, side, ::circle) else centered(canvas, side.logo())
    }

    private fun legacy(scale: Double, size: Double, shape: (Double, Double) -> Shape) =
        cutOut(px(LEGACY_ICON, scale), px(size, scale), shape)

    /** Découpe dans une forme de [side] pixels ce que montre la fenêtre visible. */
    private fun cutOut(canvas: Int, side: Int, shape: (Double, Double) -> Shape) = drawSquare(canvas) {
        val inset = (canvas - side) / 2
        color = NIGHT
        fill(shape(inset.toDouble(), side.toDouble()))
        composite = AlphaComposite.SrcAtop
        drawImage(centered(canvas, if (artwork.isPhoto) side else side.logo()), 0, 0, null)
    }

    private fun centered(canvas: Int, side: Int) = drawSquare(canvas) {
        drawImage(artwork.square.resized(side), (canvas - side) / 2, (canvas - side) / 2, null)
    }

    private fun mirrored(canvas: Int, side: Int): BufferedImage {
        val photo = artwork.square.resized(side)
        val inset = (canvas - side) / 2
        fun reflect(position: Int) = when {
            position < inset -> inset - 1 - position
            position >= inset + side -> 2 * side - 1 - (position - inset)
            else -> position - inset
        }
        val layer = BufferedImage(canvas, canvas, BufferedImage.TYPE_INT_ARGB)
        for (y in 0 until canvas) for (x in 0 until canvas) layer.setRGB(x, y, photo.getRGB(reflect(x), reflect(y)))
        return layer
    }

    private fun opacity(darkness: Double) = 1 - DETAIL_CONTRAST * darkness.coerceAtLeast(0.0)

    private fun luminance(color: Color) = (0.2126 * color.red + 0.7152 * color.green + 0.0722 * color.blue) / 255

    /** Taille du logo dans une fenêtre visible de tant de pixels. */
    private fun Int.logo() = (this * LOGO / WINDOW).roundToInt()

    private fun px(dp: Double, scale: Double) = (dp * scale).roundToInt()

    private fun circle(inset: Double, side: Double): Shape = Ellipse2D.Double(inset, inset, side, side)
}
