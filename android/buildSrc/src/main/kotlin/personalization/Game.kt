package personalization

private const val STEP_EXAMPLE = """{ "id": "fin", "text": "Fin" }"""
private const val OPTION_EXAMPLE = """{ "label": "Oui", "next": "fin" }"""

/** Étape du jeu, avec les identifiants des étapes auxquelles elle mène. */
private class Step(val id: String, val nexts: List<String>, val json: JsonValue, val place: Place)

/**
 * Vérifie `game.json` : les étapes sont complètes, bien reliées, et mènent toutes à une fin. Rend vrai si le jeu est
 * activé.
 */
internal fun checkGame(json: JsonValue, place: Place): Boolean {
    val game = Fields.of(json, place, """{ "enabled": false }""", "enabled", "steps") ?: return false
    val enabled = game["enabled"]
    if (enabled is JsonBoolean && !enabled.value) return false
    if (enabled != null && enabled !is JsonBoolean) {
        game.error("« enabled » doit valoir true ou false, sans guillemets", field = "enabled")
    }

    val knownErrors = place.report.errors.size
    val items = game.list("steps", STEP_EXAMPLE, required = true)
    val ids = items.map(::idOf)
    val steps = items.mapIndexedNotNull { index, item ->
        val id = ids[index]
        val stepPlace = place.at(if (id == null) "étape ${index + 1}" else "étape « $id »")
        if (id in ids.take(index).filterNotNull()) stepPlace.error(item, "une autre étape porte déjà cet « id »")
        readStep(item, ids.filterNotNull(), stepPlace)
    }
    if (place.report.errors.size == knownErrors) checkEndings(steps)
    return true
}

private fun idOf(step: JsonValue) =
    ((step as? JsonObject)?.fields?.get("id") as? JsonText)?.value?.trim()?.ifEmpty { null }

private fun readStep(json: JsonValue, ids: List<String>, place: Place): Step? {
    val step = Fields.of(json, place, STEP_EXAMPLE, "id", "question", "options", "text", "autoCloseSeconds")
        ?: return null
    when {
        step["question"] != null && step["text"] != null -> step.error("gardez « question » ou « text », pas les deux")
        step["question"] != null -> step.requiredText("question")
        step["text"] != null -> step.requiredText("text")
        step.lacks("question") && step.lacks("text") -> step.error("il manque « question », ou « text » pour finir le jeu")
    }
    val delay = step["autoCloseSeconds"]
    if (delay != null && !isPositive(delay)) {
        step.error("« autoCloseSeconds » doit être un nombre de secondes supérieur à 0", field = "autoCloseSeconds")
    }
    val nexts = step.list("options", OPTION_EXAMPLE, required = step["question"] != null)
        .mapIndexedNotNull { index, option -> readNext(option, ids, place.at("réponse ${index + 1}")) }
    return step.requiredText("id")?.let { Step(it, nexts, json, place) }
}

/** Identifiant de l'étape à laquelle mène une réponse. */
private fun readNext(json: JsonValue, ids: List<String>, place: Place): String? {
    val option = Fields.of(json, place, OPTION_EXAMPLE, "label", "next") ?: return null
    option.requiredText("label")
    val next = option.requiredText("next") ?: return null
    if (next !in ids) {
        val help = didYouMean(closest(next, ids))
        option.error("« next » mène à « $next », une étape qui n'existe pas. $help".trim(), field = "next")
    }
    return next
}

private fun isPositive(value: JsonValue) = value is JsonNumber && value.source.toDouble() > 0

/** L'app écarte un jeu où l'on pourrait tourner en rond sans jamais atteindre une fin. */
private fun checkEndings(steps: List<Step>) {
    val finishing = mutableSetOf<String>()
    while (steps.any { (it.nexts.isEmpty() || it.nexts.any(finishing::contains)) && finishing.add(it.id) }) Unit
    for (step in steps.filterNot { it.id in finishing }) {
        step.place.error(step.json, "aucune réponse ne permet d'atteindre la fin du jeu")
    }
}
