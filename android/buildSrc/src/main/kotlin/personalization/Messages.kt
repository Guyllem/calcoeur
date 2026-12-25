package personalization

import java.math.BigDecimal
import java.math.MathContext
import java.text.Normalizer

private const val EXAMPLE = """{ "text": "Coucou" }"""
private val SPACES = Regex("(?U)\\s")
private val ACCENTS = Regex("\\p{M}+")

/** Formats de son que lisent tous les téléphones. */
internal val SOUNDS = listOf("mp3", "m4a", "aac", "ogg", "opus", "wav", "flac", "amr", "3gp", "mp4")

/** La calculatrice compte jusqu'à 10^309 et compare douze chiffres. */
private const val TOO_LARGE = 309
private val COMPARED = MathContext(12)
private val NUMBER = Regex("[-−]?([0-9]+[.,]?[0-9]*|[.,][0-9]+)([eE][+-]?[0-9]+)?")

/**
 * Vérifie `messages.json` : chaque message a un texte, son éventuel son figure parmi [sounds], et deux messages ne se
 * cachent pas sur le même nombre.
 */
internal fun checkMessages(json: JsonValue, sounds: List<String>, place: Place) {
    if (json !is JsonArray) {
        place.error(json, "les messages s'écrivent dans une liste, entre crochets : [ $EXAMPLE ]")
        return
    }
    val secrets = mutableMapOf<BigDecimal, Int>()
    json.items.forEachIndexed { index, item ->
        val message = Fields.of(item, place.at("message ${index + 1}"), EXAMPLE, "text", "audio", "when")
            ?: return@forEachIndexed
        message.requiredText("text")
        message.text("audio")?.let { sound -> soundProblem(sound, sounds) }?.let { message.error(it, field = "audio") }
        val secret = message["when"] ?: return@forEachIndexed
        val number = numberIn(secret)
        val twin = number?.let { secrets.putIfAbsent(it, index + 1) }
        val problem = when {
            number == null -> "« when » doit être un nombre, comme \"1402\" ou \"3,14\""
            number.magnitude() >= TOO_LARGE -> "« when » est trop grand pour la calculatrice"
            twin != null -> "le message $twin a déjà ce « when », celui-ci n'apparaîtrait jamais. Réunissez les deux textes"
            else -> return@forEachIndexed
        }
        message.error(problem, field = "when")
    }
}

/** Ce qui empêchera d'entendre [sound], ou `null` si tout va bien. */
private fun soundProblem(sound: String, sounds: List<String>): String? = when {
    sounds.none { it.withoutAccents() == sound.withoutAccents() } ->
        "le son « $sound » est introuvable dans audio/. ${didYouMean(closest(sound, sounds))}".trim()
    sound.substringAfterLast('.').lowercase() !in SOUNDS ->
        "les téléphones ne lisent pas « $sound ». Formats possibles : ${SOUNDS.joinToString { ".$it" }}"
    else -> null
}

/** Un nom sans majuscules ni accents, qu'un Mac n'écrit pas comme un clavier. L'app compare les sons de même. */
internal fun String.withoutAccents() = Normalizer.normalize(this, Normalizer.Form.NFD).replace(ACCENTS, "").lowercase()

/** Lit les écritures que l'app sait lire, espaces et virgule compris. */
private fun numberIn(value: JsonValue): BigDecimal? {
    val text = when (value) {
        is JsonNumber -> value.source
        is JsonText -> value.value.replace(SPACES, "")
        else -> return null
    }
    if (!NUMBER.matches(text)) return null
    return try {
        BigDecimal(text.replace(',', '.').replace('−', '-')).round(COMPARED).stripTrailingZeros()
    } catch (_: NumberFormatException) {
        BigDecimal.TEN.pow(TOO_LARGE)
    }
}

private fun BigDecimal.magnitude() = if (signum() == 0) 0 else precision() - scale() - 1
