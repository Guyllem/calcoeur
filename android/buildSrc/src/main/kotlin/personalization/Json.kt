package personalization

/** Valeur d'un fichier JSON, avec la ligne où elle commence. */
internal sealed interface JsonValue {
    val line: Int
}

internal data class JsonObject(val fields: Map<String, JsonValue>, override val line: Int) : JsonValue

internal data class JsonArray(val items: List<JsonValue>, override val line: Int) : JsonValue

internal data class JsonText(val value: String, override val line: Int) : JsonValue

internal data class JsonNumber(val source: String, override val line: Int) : JsonValue

internal data class JsonBoolean(val value: Boolean, override val line: Int) : JsonValue

internal data class JsonNull(override val line: Int) : JsonValue

/** Faute d'écriture dans un JSON, décrite pour quelqu'un qui n'en a jamais fait. */
internal class JsonSyntaxException(val line: Int, val problem: String) : Exception("ligne $line : $problem")

/**
 * Lit [source] aussi strictement que l'app, qui ignorerait un fichier mal écrit.
 *
 * Les bibliothèques JSON décrivent les fautes en anglais et ne retiennent pas la
 * ligne des valeurs : d'où cet analyseur, limité à ce besoin.
 */
internal fun parseJson(source: String): JsonValue = JsonParser(source).parse()

private class JsonParser(private val source: String) {
    private var position = 0
    private var line = 1

    fun parse(): JsonValue {
        skipSpaces()
        if (peek() == null) fail("le fichier est vide")
        val value = readValue()
        if (peek() != null) fail("${shown()} est en trop après la fin")
        return value
    }

    /** Lit une valeur et les espaces qui la suivent. */
    private fun readValue(): JsonValue {
        val start = line
        val value = when (peek()) {
            '{' -> JsonObject(readFields(), start)
            '[' -> JsonArray(buildList { readItems(']') { readValue().also(::add) } }, start)
            '"' -> JsonText(readText(), start)
            else -> readWord()
        }
        skipSpaces()
        return value
    }

    private fun readFields() = buildMap {
        readItems('}') {
            if (peek() != '"') unexpected("un nom entre guillemets est attendu")
            val name = readText()
            if (name in this) fail("« $name » est écrit deux fois dans le même bloc")
            skipSpaces()
            if (peek() != ':') unexpected("« : » est attendu après « $name »")
            position++
            skipSpaces()
            readValue().also { put(name, it) }
        }
    }

    /** Lit des éléments séparés par des virgules, jusqu'à [end]. */
    private fun readItems(end: Char, readItem: () -> JsonValue) {
        val start = line
        position++
        skipSpaces()
        while (peek() != end) {
            val item = readItem()
            when (val next = peek()) {
                end -> break
                ',' -> skipComma(end)
                null -> fail("il manque « $end » pour fermer le bloc ouvert ligne $start")
                else -> fail(missingComma(item, next))
            }
        }
        position++
    }

    private fun skipComma(end: Char) {
        val comma = line
        position++
        skipSpaces()
        if (peek() == end) throw JsonSyntaxException(comma, "virgule en trop, rien ne la suit")
    }

    private fun missingComma(before: JsonValue, next: Char) = when {
        before is JsonNumber && next.isDigit() -> "${shown()} est en trop. $QUOTED_NUMBER"
        before is JsonText && next !in STARTS -> "${shown()} est en trop. Un guillemet dans un texte s'écrit \\\""
        else -> "il manque une virgule avant ${shown()}"
    }

    private fun readText(): String {
        val start = ++position
        return buildString {
            while (peek() != '"') {
                val char = peek()
                when {
                    char == null || char == '\n' || char == '\r' -> {
                        val excerpt = source.substring(start, position).take(EXCERPT_LENGTH)
                        fail("il manque le guillemet final de « $excerpt ». Un retour à la ligne s'écrit \\n")
                    }
                    char < ' ' -> fail("tabulation dans un texte : remplacez-la par une espace")
                    char == '\\' -> append(readEscape())
                    else -> append(char).also { position++ }
                }
            }
            position++
        }
    }

    private fun readEscape(): Char {
        val code = source.getOrNull(position + 1)
        val char = when (code) {
            '"', '\\', '/' -> code
            'b' -> '\b'
            'f' -> '\u000C'
            'n' -> '\n'
            'r' -> '\r'
            't' -> '\t'
            'u' -> UNICODE.matchAt(source, position + 2)?.value?.toInt(16)?.toChar()
                ?: fail("« \\u » doit être suivi de quatre chiffres hexadécimaux")
            else -> fail("« \\${code ?: ""} » n'existe pas. Pour écrire « \\ » dans un texte, doublez-la")
        }
        position += if (code == 'u') 2 + UNICODE_LENGTH else 2
        return char
    }

    /** Lit un nombre, `true`, `false` ou `null`. */
    private fun readWord(): JsonValue {
        val word = WORD.matchAt(source, position)?.value ?: unexpected("une valeur est attendue")
        val value = when {
            word == "true" || word == "false" -> JsonBoolean(word == "true", line)
            word == "null" -> JsonNull(line)
            NUMBER.matches(word) -> JsonNumber(word, line)
            word.first().isDigit() -> fail("« $word » n'est pas un nombre valide. $QUOTED_NUMBER")
            else -> fail("« $word » n'est pas reconnu : un texte s'écrit entre guillemets")
        }
        position += word.length
        return value
    }

    private fun peek(): Char? = source.getOrNull(position)

    private fun skipSpaces() {
        while (true) {
            when (peek()) {
                '\n' -> line++
                ' ', '\t', '\r' -> Unit
                else -> return
            }
            position++
        }
    }

    private fun unexpected(expected: String): Nothing = when (peek()) {
        null -> fail("le fichier s'arrête trop tôt : $expected")
        in CURLY_QUOTES -> fail("des guillemets droits (\") sont attendus, pas ${shown()}")
        in '0'..'9' -> fail("$expected, pas ${shown()}. $QUOTED_NUMBER")
        else -> fail("$expected, pas ${shown()}")
    }

    /** Caractère courant, nommé par son code s'il est invisible. */
    private fun shown(): String {
        val char = source[position]
        val visible = !char.isWhitespace() && !char.isISOControl() && char.category != CharCategory.FORMAT
        return if (visible) "« $char »" else "le caractère invisible U+%04X".format(char.code)
    }

    private fun fail(problem: String): Nothing = throw JsonSyntaxException(line, problem)

    private companion object {
        const val EXCERPT_LENGTH = 30
        const val UNICODE_LENGTH = 4
        const val STARTS = "\"{["
        const val CURLY_QUOTES = "“”„«»‘’'"
        const val QUOTED_NUMBER = "Avec une virgule, des espaces ou un zéro devant, un nombre s'écrit entre guillemets"
        val UNICODE = Regex("[0-9a-fA-F]{$UNICODE_LENGTH}")
        val WORD = Regex("[\\p{L}0-9+.-]+")
        val NUMBER = Regex("-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?")
    }
}
