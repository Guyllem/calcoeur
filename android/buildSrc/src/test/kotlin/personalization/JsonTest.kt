package personalization

import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class JsonTest {
    @Test
    fun `lit toutes les formes de valeurs et retient leur ligne`() {
        val json = parseJson("{\n  \"a\": [1, -2.5e3],\n  \"b\": \"é\\n\\u00e9\\\"\", \"c\": true, \"d\": null\n}")

        assertEquals(
            JsonObject(
                mapOf(
                    "a" to JsonArray(listOf(JsonNumber("1", 2), JsonNumber("-2.5e3", 2)), 2),
                    "b" to JsonText("é\né\"", 3),
                    "c" to JsonBoolean(true, 3),
                    "d" to JsonNull(3),
                ),
                1,
            ),
            json,
        )
    }

    @Test
    fun `accepte les blocs vides et les fins de ligne Windows`() {
        assertEquals(JsonArray(listOf(JsonObject(emptyMap(), 2)), 1), parseJson("[\r\n{}\r\n]\r\n"))
    }

    @Test
    fun `explique une virgule en trop ou manquante`() {
        assertProblem(line = 2, "virgule en trop", "[\n  1,\n]")
        assertProblem(line = 3, "il manque une virgule avant « { »", "[\n  {}\n  {}\n]")
        assertProblem(line = 1, "il manque une virgule avant « \" »", """{ "a": "b" "c": "d" }""")
    }

    @Test
    fun `explique les guillemets mal places`() {
        assertProblem(line = 1, "\\\"", """[ "Il dit "oui"" ]""")
        assertProblem(line = 2, "guillemet final", "[\n\"Coucou,\n\"Toi\" ]")
        assertProblem(line = 1, "guillemets droits", "[ “Coucou” ]")
        assertProblem(line = 1, "guillemets droits", "{ 'text': 1 }")
    }

    @Test
    fun `explique un nombre mal ecrit`() {
        assertProblem(line = 1, "entre guillemets", """{ "when": 3,14 }""")
        assertProblem(line = 1, "entre guillemets", """{ "when": 1 000 }""")
        assertProblem(line = 1, "entre guillemets", """{ "when": 0402 }""")
    }

    @Test
    fun `explique un bloc jamais ferme`() {
        assertProblem(line = 3, "« } » pour fermer le bloc ouvert ligne 2", "[\n  { \"a\": 1\n")
        assertProblem(line = 1, "s'arrête trop tôt", """{ "a":""")
        assertProblem(line = 1, "vide", " ")
    }

    @Test
    fun `refuse ce que l'app refuserait`() {
        assertProblem(line = 1, "« oui »", """{ "enabled": oui }""")
        assertProblem(line = 1, "« \\p »", """[ "C:\photos" ]""")
        assertProblem(line = 1, "\\u", """[ "\u12" ]""")
        assertProblem(line = 1, "tabulation", "[ \"a\tb\" ]")
        assertProblem(line = 1, "deux fois", """{ "text": "a", "text": "b" }""")
        assertProblem(line = 2, "après la fin", "[]\n[]")
        assertProblem(line = 1, "« : »", """{ "text" "a" }""")
        assertProblem(line = 1, "U+00A0", "[\u00A01]")
    }

    private fun assertProblem(line: Int, expected: String, source: String) {
        val error = assertFailsWith<JsonSyntaxException>(source) { parseJson(source) }
        assertContains(error.problem, expected)
        assertEquals(line, error.line, error.problem)
    }
}
