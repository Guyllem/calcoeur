package personalization

/** Champs d'un bloc JSON, lus en signalant ceux qui manquent ou sont mal écrits. */
internal class Fields(private val block: JsonObject, private val place: Place, allowed: List<String>) {
    /** Champs que la personne voulait écrire, déduits des noms inconnus. */
    private val mistyped = (block.fields.keys - allowed.toSet()).mapNotNull { name ->
        val intended = closest(name, allowed)
        val help = if (intended == null) "Champs possibles : ${allowed.joinToString()}" else didYouMean(intended)
        error("« $name » n'est pas un champ connu. $help", field = name)
        intended
    }

    /** Valeur du champ [name], ou `null` s'il est absent. */
    operator fun get(name: String): JsonValue? = block.fields[name].takeUnless { it is JsonNull }

    /** Vrai si [name] manque, sauf si une faute de frappe déjà signalée l'explique. */
    fun lacks(name: String) = this[name] == null && name !in mistyped

    /** Texte du champ [name] sans les espaces autour, ou `null` s'il est absent ou vide. */
    fun text(name: String): String? {
        val value = this[name] ?: return null
        if (value is JsonText) return value.value.trim().ifEmpty { null }
        error("« $name » doit être un texte entre guillemets", field = name)
        return null
    }

    fun requiredText(name: String): String? {
        val text = text(name)
        if (text == null && lacks(name)) error("il manque « $name »")
        if (text == null && this[name] is JsonText) error("« $name » est vide", field = name)
        return text
    }

    /** Éléments de la liste [name], qui doit en contenir au moins un si elle est [required]. */
    fun list(name: String, example: String, required: Boolean): List<JsonValue> {
        val value = this[name]
        val items = (value as? JsonArray)?.items.orEmpty()
        val isWrong = if (value is JsonArray) required && items.isEmpty() else value != null || required && lacks(name)
        if (isWrong) error("« $name » doit être une liste, comme [ $example ]", field = name)
        return items
    }

    /** Signale un [problem] du bloc, à la ligne de [field] s'il est précisé et présent. */
    fun error(problem: String, field: String? = null) = place.error(block.fields[field] ?: block, problem)

    companion object {
        /** Ouvre [json] s'il s'agit bien d'un bloc, sinon signale la forme attendue par un [example]. */
        fun of(json: JsonValue, place: Place, example: String, vararg allowed: String): Fields? {
            if (json is JsonObject) return Fields(json, place, allowed.toList())
            place.error(json, "un bloc est attendu ici, comme $example")
            return null
        }
    }
}
