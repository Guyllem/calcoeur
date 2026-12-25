package personalization

private const val MAX_DISTANCE = 2

/** Candidat que [word] voulait sans doute désigner : même nom à la casse, à l'extension ou à deux lettres près. */
internal fun closest(word: String, candidates: Collection<String>): String? {
    val name = word.comparable()
    return candidates
        .associateWith { distance(name, it.comparable()) }
        .filterValues { it <= MAX_DISTANCE && it < name.length }
        .minByOrNull { it.value }
        ?.key
}

internal fun didYouMean(candidate: String?) = if (candidate == null) "" else "Vouliez-vous dire « $candidate » ?"

private fun String.comparable() = substringAfterLast('/').substringBeforeLast('.').lowercase()

/** Nombre de lettres à changer, ajouter ou retirer pour passer de [a] à [b]. */
private fun distance(a: String, b: String): Int {
    var previous = IntArray(b.length + 1) { it }
    for (i in a.indices) {
        val current = IntArray(b.length + 1)
        current[0] = i + 1
        for (j in b.indices) {
            val change = previous[j] + if (a[i] == b[j]) 0 else 1
            current[j + 1] = minOf(change, previous[j + 1] + 1, current[j] + 1)
        }
        previous = current
    }
    return previous.last()
}
