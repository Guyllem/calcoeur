package personalization

import java.awt.Graphics2D
import java.awt.image.BufferedImage

/** Dessine une image d'essai. */
internal fun image(width: Int, height: Int, type: Int, paint: Graphics2D.() -> Unit): BufferedImage {
    val image = BufferedImage(width, height, type)
    val graphics = image.createGraphics()
    graphics.paint()
    graphics.dispose()
    return image
}

/** Coordonnées des pixels à demi opaques au moins. */
internal fun BufferedImage.visiblePixels(): List<Pair<Int, Int>> = buildList {
    for (y in 0 until height) for (x in 0 until width) if (getRGB(x, y) ushr 24 >= 128) add(x to y)
}
