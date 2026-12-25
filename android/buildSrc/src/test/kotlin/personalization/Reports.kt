package personalization

import kotlin.test.assertContains
import kotlin.test.assertEquals

/** Erreurs signalées par [check] sur le contenu [source] d'un fichier nommé [file]. */
internal fun errorsIn(file: String, source: String, check: (JsonValue, Place) -> Unit): List<String> =
    Report().also { check(parseJson(source), Place(file, it)) }.errors

/** Vérifie qu'il y a exactement une erreur, qui contient chacun de ces extraits. */
internal fun List<String>.assertOnly(vararg excerpts: String) {
    assertEquals(1, size, toString())
    excerpts.forEach { assertContains(single(), it) }
}
