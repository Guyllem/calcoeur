package personalization

import java.awt.geom.AffineTransform
import java.awt.image.BufferedImage
import java.nio.ByteBuffer
import java.nio.ByteOrder

private const val STRAIGHT = 1

/** Début de tout segment JPEG, puis « Exif » en tête de celui qui nous intéresse. */
private const val SEGMENT = 0xFF.toByte()
private const val EXIF = 0x45786966

private const val ORIENTATION_TAG: Short = 0x0112

/**
 * Orientation notée par l'appareil photo dans un JPEG, de 1 (droite) à 8.
 *
 * Un téléphone enregistre souvent une photo couchée, avec la consigne de la
 * tourner à l'affichage ; Java ignore cette consigne.
 */
internal fun photoOrientation(content: ByteArray): Int = try {
    exif(ByteBuffer.wrap(content))?.let(::orientation) ?: STRAIGHT
} catch (_: IndexOutOfBoundsException) {
    STRAIGHT
}

/** Redresse une image carrée : un miroir éventuel, puis des quarts de tour. */
internal fun BufferedImage.upright(orientation: Int): BufferedImage {
    val quarterTurns = when (orientation) {
        3, 4 -> 2
        5, 8 -> 3
        6, 7 -> 1
        else -> 0
    }
    val transform = AffineTransform.getQuadrantRotateInstance(quarterTurns, width / 2.0, width / 2.0)
    if (orientation in listOf(2, 4, 5, 7)) {
        transform.concatenate(AffineTransform(-1.0, 0.0, 0.0, 1.0, width.toDouble(), 0.0))
    }
    return if (transform.isIdentity) this else drawSquare(width) { drawImage(this@upright, transform, null) }
}

/** Informations Exif d'un JPEG, au format TIFF. */
private fun exif(jpeg: ByteBuffer): ByteBuffer? {
    var position = 2
    while (jpeg.get(position) == SEGMENT) {
        val length = jpeg.getShort(position + 2).toInt() and 0xFFFF
        if (jpeg.getInt(position + 4) == EXIF) return jpeg.slice(position + 10, length - 8)
        position += 2 + length
    }
    return null
}

private fun orientation(tiff: ByteBuffer): Int? {
    tiff.order(if (tiff.get(0) == 'I'.code.toByte()) ByteOrder.LITTLE_ENDIAN else ByteOrder.BIG_ENDIAN)
    val directory = tiff.getInt(4)
    return (0 until tiff.getShort(directory))
        .map { directory + 2 + 12 * it }
        .firstOrNull { tiff.getShort(it) == ORIENTATION_TAG }
        ?.let { tiff.getShort(it + 8).toInt() }
}
