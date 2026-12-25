package personalization

/** Ce qui ne va pas dans les contenus : une erreur arrête la construction, pas un avertissement. */
internal class Report {
    val errors = mutableListOf<String>()
    val warnings = mutableListOf<String>()
}

/** Endroit d'un fichier JSON : précède chaque erreur signalée à [report]. */
internal class Place(private val file: String, val report: Report, private val label: String? = null) {
    /** Le même fichier, à l'endroit nommé [label] : « message 3 », par exemple. */
    fun at(label: String) = Place(file, report, listOfNotNull(this.label, label).joinToString())

    fun error(value: JsonValue, problem: String) {
        report.errors += listOfNotNull(file, "ligne ${value.line}", label).joinToString() + " : $problem"
    }
}
