package personalization

private const val EXAMPLE = """{ "text": "Coucou" }"""
private val SPACES = Regex("(?U)\\s")
private val NUMBER = Regex("[-−]?([0-9]+[.,]?[0-9]*|[.,][0-9]+)([eE][+-]?[0-9]+)?")

/** Vérifie `messages.json` : chaque message a un texte, et son éventuel son figure parmi [sounds]. */
internal fun checkMessages(json: JsonValue, sounds: List<String>, place: Place) {
    if (json !is JsonArray) {
        place.error(json, "les messages s'écrivent dans une liste, entre crochets : [ $EXAMPLE ]")
        return
    }
    json.items.forEachIndexed { index, item ->
        val message = Fields.of(item, place.at("message ${index + 1}"), EXAMPLE, "text", "audio", "when")
            ?: return@forEachIndexed
        message.requiredText("text")
        val sound = message.text("audio")
        if (sound != null && sound !in sounds) {
            val help = didYouMean(closest(sound, sounds))
            message.error("le son « $sound » est introuvable dans audio/. $help".trim(), field = "audio")
        }
        val secret = message["when"]
        if (secret != null && !isNumber(secret)) {
            message.error("« when » doit être un nombre, comme \"1402\" ou \"3,14\"", field = "when")
        }
    }
}

/** Reconnaît les écritures que l'app sait lire, espaces et virgule compris. */
private fun isNumber(value: JsonValue) = when (value) {
    is JsonNumber -> true
    is JsonText -> NUMBER.matches(value.value.replace(SPACES, ""))
    else -> false
}
