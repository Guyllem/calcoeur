package personalization

import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals

class CalculatorTest {
    @Test
    fun `accepte chaque champ seul et toutes les touches`() {
        val sources = listOf(
            "{}",
            """{ "style": "velvet" }""",
            """{ "style": "outline" }""",
            """{ "style": "hairline" }""",
            """{ "keys": [["deg"]] }""",
            """{ "keys": [
                ["MC", "MR", "M+", "M-", "Ans", "x10n"], ["n!", "nCr", "nPr", "|x|", "1/x", "e"],
                ["ln", "log", "x2", "nroot", "cbrt", "pi"], ["inv", "hyp", "sin", "cos", "tan", "sqrt"]
            ] }""",
        )
        for (source in sources) assertEquals(emptyList(), errors(source), source)
    }

    @Test
    fun `refuse un style inconnu`() {
        errors("""{ "style": "neon" }""").assertOnly("calculator.json, ligne 1", "« neon »", "velvet", "outline", "hairline")
    }

    @Test
    fun `refuse une touche inconnue ou en double`() {
        errors("{ \"keys\": [\n[\"sin\"],\n[\"sinus\"] ] }")
            .assertOnly("ligne 3", "rangée 2", "« sinus »", "nroot", "deg")
        errors("""{ "keys": [["sin"], ["cos", "sin"]] }""").assertOnly("rangée 2", "« sin »", "deux fois")
        errors("""{ "keys": [["sin", 3]] }""").assertOnly("rangée 1", "entre guillemets")
    }

    @Test
    fun `refuse une grille trop grande ou vide`() {
        errors("""{ "keys": [["e"], ["pi"], ["ln"], ["log"], ["sin"]] }""").assertOnly("« keys »", "4 rangées")
        errors("""{ "keys": [["e", "pi", "ln", "log", "sin", "cos", "tan"]] }""").assertOnly("rangée 1", "6 touches")
        errors("""{ "keys": [[]] }""").assertOnly("rangée 1", "vide")
        for (keys in listOf("[]", "\"sin\"")) errors("""{ "keys": $keys }""").assertOnly("« keys »", "liste")
        errors("""{ "keys": ["sin"] }""").assertOnly("rangée 1", "liste")
    }

    @Test
    fun `avertit de rangees inegales, sans arreter la construction`() {
        assertContains(report("""{ "keys": [["sin", "cos"], ["tan"]] }""").warnings.single(), "même nombre de touches")
        assertEquals(emptyList(), report("""{ "keys": [["sin", "cos"], ["tan"]] }""").errors)
        assertEquals(emptyList(), report("""{ "keys": [["sin", "cos"], ["tann"]] }""").warnings)
    }

    private fun errors(source: String) = report(source).errors

    private fun report(source: String) =
        Report().also { checkCalculator(parseJson(source), Place("calculator.json", it)) }
}
