package personalization

private const val EXAMPLE = """{ "style": "outline" }"""
private const val ROW_EXAMPLE = """["sin", "cos", "tan"]"""
private const val MAX_ROWS = 4
private const val MAX_KEYS = 6

private val STYLES = listOf("velvet", "outline", "hairline")

/** Touches du volet scientifique, sous les noms que l'app connaît (`PanelKey`). */
private val KEYS = listOf(
    "MC", "MR", "M+", "M-", "Ans", "x10n",
    "n!", "nCr", "nPr", "|x|", "1/x", "e",
    "ln", "log", "x2", "nroot", "cbrt", "pi",
    "inv", "hyp", "sin", "cos", "tan", "sqrt",
    "deg",
)

/** Vérifie `calculator.json` : le style existe, et l'app acceptera la grille de touches. */
internal fun checkCalculator(json: JsonValue, place: Place) {
    val calculator = Fields.of(json, place, EXAMPLE, "style", "keys") ?: return
    val style = calculator.text("style")
    if (style != null && style !in STYLES) {
        calculator.error("le style « $style » n'existe pas. Styles possibles : ${STYLES.joinToString()}", field = "style")
    }
    val keys = calculator["keys"] ?: return
    val knownErrors = place.report.errors.size
    val rows = calculator.list("keys", ROW_EXAMPLE, required = true)
    if (rows.size > MAX_ROWS) calculator.error("« keys » contient au plus $MAX_ROWS rangées", field = "keys")
    val used = mutableSetOf<String>()
    rows.forEachIndexed { index, row -> checkRow(row, used, place.at("rangée ${index + 1}")) }
    if (place.report.errors.size == knownErrors && rows.distinctBy { (it as JsonArray).items.size }.size > 1) {
        place.warn(keys, "les rangées n'ont pas le même nombre de touches, elles ne seront pas alignées")
    }
}

/** Vérifie une rangée, sachant les touches déjà placées, [used]. */
private fun checkRow(row: JsonValue, used: MutableSet<String>, place: Place) {
    if (row !is JsonArray) return place.error(row, "une rangée est une liste, comme $ROW_EXAMPLE")
    if (row.items.isEmpty()) place.error(row, "cette rangée est vide : ajoutez-y une touche ou retirez-la")
    if (row.items.size > MAX_KEYS) place.error(row, "une rangée contient au plus $MAX_KEYS touches")
    for (item in row.items) {
        val key = (item as? JsonText)?.value?.trim()
        when {
            key == null -> place.error(item, "le nom d'une touche s'écrit entre guillemets")
            key !in KEYS ->
                place.error(item, "la touche « $key » n'existe pas. Touches possibles : ${KEYS.joinToString()}")
            !used.add(key) -> place.error(item, "la touche « $key » est placée deux fois")
        }
    }
}
