package personalization

import java.awt.image.BufferedImage
import java.io.File
import javax.imageio.ImageIO

/** Pixels par dp de chaque densité d'écran. */
private val DENSITIES = mapOf("mdpi" to 1.0, "hdpi" to 1.5, "xhdpi" to 2.0, "xxhdpi" to 3.0, "xxxhdpi" to 4.0)

/** Remplit [directory], un dossier `res` généré, avec le nom de l'app et toutes les formes de son icône. */
internal fun writeAppResources(name: String, artwork: Artwork, directory: File) {
    directory.deleteRecursively()
    directory.write("values/strings.xml", stringsXml(name))

    val icon = adaptiveIconXml(isPhoto = artwork.isPhoto)
    directory.write("mipmap-anydpi-v26/ic_launcher.xml", icon)
    directory.write("mipmap-anydpi-v26/ic_launcher_round.xml", icon)

    val renderer = IconRenderer(artwork)
    for ((density, scale) in DENSITIES) {
        directory.write("mipmap-$density/ic_launcher.png", renderer.rounded(scale))
        directory.write("mipmap-$density/ic_launcher_round.png", renderer.round(scale))
        directory.write("mipmap-$density/ic_launcher_foreground.png", renderer.foreground(scale))
        if (!artwork.isPhoto) directory.write("mipmap-$density/ic_launcher_monochrome.png", renderer.monochrome(scale))
        directory.write("drawable-$density/splash_icon.png", renderer.splash(scale))
    }
}

/** Les guillemets autour du nom protègent les espaces, `@` et `?` ; `formatted` autorise plusieurs `%`. */
private fun stringsXml(name: String): String {
    val escaped = name
        .replace(Regex("[\\\\'\"]")) { "\\${it.value}" }
        .replace("&", "&amp;")
        .replace("<", "&lt;")
    return """
        <?xml version="1.0" encoding="utf-8"?>
        <resources>
            <string name="app_name" formatted="false" translatable="false">"$escaped"</string>
        </resources>
    """.trimIndent()
}

private fun adaptiveIconXml(isPhoto: Boolean) = """
    <?xml version="1.0" encoding="utf-8"?>
    <adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
        <background android:drawable="@color/night" />
        <foreground android:drawable="@mipmap/ic_launcher_foreground" />
        ${if (isPhoto) "" else """<monochrome android:drawable="@mipmap/ic_launcher_monochrome" />"""}
    </adaptive-icon>
""".trimIndent()

private fun File.write(path: String, content: String) = target(path).writeText(content)

private fun File.write(path: String, image: BufferedImage) {
    ImageIO.write(image, "png", target(path))
}

private fun File.target(path: String) = resolve(path).apply { parentFile.mkdirs() }
