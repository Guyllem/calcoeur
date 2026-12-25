package personalization

import java.awt.Graphics2D
import java.awt.RenderingHints.KEY_ANTIALIASING
import java.awt.RenderingHints.KEY_INTERPOLATION
import java.awt.RenderingHints.VALUE_ANTIALIAS_ON
import java.awt.RenderingHints.VALUE_INTERPOLATION_BILINEAR
import java.awt.image.BufferedImage

/** Dessine une image carrée de [side] pixels, transparente au départ. */
internal fun drawSquare(side: Int, paint: Graphics2D.() -> Unit): BufferedImage {
    val image = BufferedImage(side, side, BufferedImage.TYPE_INT_ARGB_PRE)
    val graphics = image.createGraphics()
    graphics.setRenderingHint(KEY_ANTIALIASING, VALUE_ANTIALIAS_ON)
    graphics.setRenderingHint(KEY_INTERPOLATION, VALUE_INTERPOLATION_BILINEAR)
    graphics.paint()
    graphics.dispose()
    return image
}

/**
 * Ramène une image carrée à [side] pixels.
 *
 * Une grande réduction se fait par moitiés : en une fois, elle sauterait des
 * pixels et les détails fins scintilleraient.
 */
internal fun BufferedImage.resized(side: Int): BufferedImage {
    var image = this
    while (image.width >= 2 * side) image = image.stretched(image.width / 2)
    return if (image.width == side) image else image.stretched(side)
}

private fun BufferedImage.stretched(side: Int) = drawSquare(side) { drawImage(this@stretched, 0, 0, side, side, null) }
