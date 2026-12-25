package personalization

import kotlin.test.Test
import kotlin.test.assertEquals

class GameTest {
    @Test
    fun `accepte un jeu complet, meme avec une boucle`() {
        val game = """
            {
              "enabled": true,
              "steps": [
                { "id": "debut", "question": "Pizza ?", "options": [
                  { "label": "Oui", "next": "fin" }, { "label": "Non", "next": "debut" }
                ] },
                { "id": "fin", "text": "Miam", "autoCloseSeconds": 2.5 }
              ]
            }
        """

        assertEquals(emptyList(), errors(game))
    }

    @Test
    fun `ne regarde pas les etapes d'un jeu desactive`() {
        assertEquals(emptyList(), errors("""{ "enabled": false }"""))
        assertEquals(emptyList(), errors("""{ "enabled": false, "steps": [ {} ] }"""))
    }

    @Test
    fun `exige au moins une etape`() {
        errors("""{ "enabled": true }""").assertOnly("game.json, ligne 1", "« steps »")
        errors("""{ "enabled": true, "steps": [] }""").assertOnly("« steps »")
        errors("""{ "enabled": "oui", "steps": [ { "id": "fin", "text": "Fin" } ] }""").assertOnly("« enabled »", "true ou false")
    }

    @Test
    fun `propose l'etape voulue quand next n'existe pas`() {
        errors(game("""{ "id": "a", "question": "?", "options": [ { "label": "Oui", "next": "fni" } ] }"""))
            .assertOnly("étape « a »", "réponse 1", "« fni »", "« fin »")
    }

    @Test
    fun `refuse deux etapes de meme identifiant`() {
        errors(game("""{ "id": "fin", "text": "Encore" }""")).assertOnly("étape « fin »", "« id »")
    }

    @Test
    fun `refuse une etape incomplete`() {
        errors(game("""{ "text": "Fin" }""")).assertOnly("étape 1", "« id »")
        errors(game("""{ "id": "a" }""")).assertOnly("étape « a »", "« question »", "« text »")
        for (options in listOf("", ", \"options\": []", ", \"options\": \"Oui\"")) {
            errors(game("""{ "id": "a", "question": "?" $options }""")).assertOnly("étape « a »", "« options »")
        }
        errors(game("""{ "id": "a", "question": "?", "options": [ { "next": "fin" } ] }"""))
            .assertOnly("réponse 1", "« label »")
        errors(game("""{ "id": "a", "text": "Fin", "autoCloseSeconds": 0 }""")).assertOnly("« autoCloseSeconds »")
    }

    @Test
    fun `refuse une etape dont on ne sort jamais`() {
        errors(game("""{ "id": "a", "question": "?", "options": [ { "label": "Encore", "next": "a" } ] }"""))
            .assertOnly("étape « a »", "fin du jeu")
    }

    private fun game(step: String) = """{ "enabled": true, "steps": [ $step, { "id": "fin", "text": "Fin" } ] }"""

    private fun errors(source: String) = errorsIn("game.json", source, ::checkGame)
}
