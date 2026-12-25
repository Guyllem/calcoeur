package personalization

import java.nio.charset.Charset

/**
 * Prépare un texte accentué pour la console.
 *
 * Flutter lit ce qu'affiche Gradle en UTF-8. Sous Windows, Java 17 l'écrit dans
 * l'encodage du système : on lui confie donc les octets UTF-8 déguisés en
 * caractères de cet encodage, qu'il recopie tels quels. Java 18 et les suivants
 * écrivent déjà en UTF-8.
 */
internal fun String.forConsole(console: Charset = Charset.defaultCharset()): String =
    if (console == Charsets.UTF_8) this else toByteArray(Charsets.UTF_8).toString(console)
