package personalization

import java.awt.image.BufferedImage
import java.io.File
import java.io.IOException
import javax.imageio.ImageIO
import javax.imageio.ImageReader
import javax.imageio.stream.MemoryCacheImageInputStream
import kotlin.math.ceil
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** Au-delà, une photo est lue un pixel sur deux ou plus, pour ménager la mémoire. */
private const val MAX_PIXELS = 40_000_000.0

/** Côté suffisant pour la plus grande image produite, celle de l'écran de lancement. */
private const val MAX_SIDE = 1024

/** Opacité, sur 255, à partir de laquelle un pixel compte dans le contour d'un logo. */
private const val VISIBLE_ALPHA = 25

/** Marge transparente qui garde un contour lisse aux extrémités d'un logo. */
private const val LOGO_BORDER = 1

/** Part de pixels visibles qui fait d'une image une photo, malgré quelques défauts de bord. */
private const val PHOTO_COVERAGE = 0.99

/** Image de départ de l'icône, ramenée à un carré : une photo le remplit, un logo s'inscrit dans son cercle. */
internal class Artwork(val square: BufferedImage, val isPhoto: Boolean)

/** Image inutilisable comme icône ; le message dit quoi faire. */
internal class ArtworkException(message: String) : Exception(message)

/** Largeur et hauteur d'une image, lues sans la décoder. */
internal fun artworkSize(file: File): Pair<Int, Int> = readImage(file.readBytes()) { getWidth(0) to getHeight(0) }

/** Lit une image de n'importe quelle taille, quel que soit le format que cache son extension. */
internal fun readArtwork(file: File): Artwork {
    val content = file.readBytes()
    val image = readImage(content) {
        val step = ceil(sqrt(getWidth(0) * getHeight(0) / MAX_PIXELS)).toInt()
        read(0, defaultReadParam.apply { setSourceSubsampling(step, step, 0, 0) })
    }
    val visible = image.outline()
    return when {
        visible.points.isEmpty() -> throw ArtworkException("cette image est entièrement transparente")
        visible.count >= PHOTO_COVERAGE * image.width * image.height -> {
            val side = minOf(image.width, image.height)
            val center = Point(image.width / 2.0, image.height / 2.0)
            Artwork(image.cropped(center, side).upright(photoOrientation(content)), isPhoto = true)
        }
        else -> {
            val circle = enclosingCircle(visible.points)
            Artwork(image.cropped(circle.center, ceil(2 * circle.radius).toInt() + 2 * LOGO_BORDER), isPhoto = false)
        }
    }
}

private fun <T> readImage(content: ByteArray, read: ImageReader.() -> T): T {
    val result = try {
        MemoryCacheImageInputStream(content.inputStream()).use { stream ->
            ImageIO.getImageReaders(stream).asSequence().firstOrNull()?.run {
                input = stream
                read()
            }
        }
    } catch (_: IOException) {
        null
    } catch (_: RuntimeException) {
        null
    }
    return result ?: throw ArtworkException(unreadable(content))
}

private fun unreadable(content: ByteArray): String {
    val header = String(content, 0, minOf(12, content.size), Charsets.ISO_8859_1)
    val format = when {
        header.startsWith("RIFF") && header.endsWith("WEBP") -> "c'est une image WebP"
        header.startsWith("ftyp", 4) -> "c'est une image HEIC ou AVIF"
        else -> "cette image est illisible"
    }
    return "$format. Ouvrez-la dans Paint, Aperçu ou un équivalent, et enregistrez-la au format PNG ou JPEG"
}

/** Pixels visibles d'une image : leur nombre, et les extrémités de chaque ligne. */
private class Outline(val count: Int, val points: List<Point>)

private fun BufferedImage.outline(): Outline {
    var count = 0
    val points = mutableListOf<Point>()
    val row = IntArray(width)
    for (y in 0 until height) {
        getRGB(0, y, width, 1, row, 0, width)
        val visible = row.count { it ushr 24 >= VISIBLE_ALPHA }
        if (visible == 0) continue
        count += visible
        val left = row.indexOfFirst { it ushr 24 >= VISIBLE_ALPHA }.toDouble()
        val right = row.indexOfLast { it ushr 24 >= VISIBLE_ALPHA } + 1.0
        for (x in listOf(left, right)) for (edge in y..y + 1) points += Point(x, edge.toDouble())
    }
    return Outline(count, points)
}

/** Carré de [side] pixels autour de [center], réduit à [MAX_SIDE] s'il est plus grand. */
private fun BufferedImage.cropped(center: Point, side: Int): BufferedImage {
    val x = (side / 2.0 - center.x).roundToInt()
    val y = (side / 2.0 - center.y).roundToInt()
    return drawSquare(side) { drawImage(this@cropped, x, y, null) }.resized(minOf(side, MAX_SIDE))
}
