package personalization

import kotlin.test.Test
import kotlin.test.assertEquals

class MessagesTest {
    @Test
    fun `accepte un texte seul, un son existant et un nombre secret`() {
        val messages = """
            [
              { "text": "Coucou" },
              { "text": "Notre chanson", "audio": "été.mp3" },
              { "text": "Sans son", "audio": null },
              { "text": "a", "when": 1402 },
              { "text": "b", "when": "1 402" },
              { "text": "c", "when": "−3,14" },
              { "text": "d", "when": "1${'\u202F'}000.5" },
              { "text": "e", "when": 1.5e3 }
            ]
        """

        assertEquals(emptyList(), errors(messages, "été.mp3"))
    }

    @Test
    fun `situe un texte absent ou vide`() {
        errors("[\n{ \"text\": \"a\" },\n{ \"text\": \"  \" }\n]").assertOnly("messages.json, ligne 3, message 2", "vide")
        errors("""[ { "audio": "a.mp3" } ]""", "a.mp3").assertOnly("message 1", "il manque « text »")
        errors("""[ { "text": 12 } ]""").assertOnly("« text »", "guillemets")
    }

    @Test
    fun `propose la bonne cle a la place d'une cle mal tapee`() {
        errors("""[ { "texte": "Coucou" } ]""").assertOnly("« texte »", "« text »")
        errors("""[ { "text": "Coucou", "couleur": "rose" } ]""").assertOnly("« couleur »", "text, audio, when")
    }

    @Test
    fun `propose le son qui ne differe que par la casse ou l'extension`() {
        val message = "[ {\n \"text\": \"Coucou\",\n \"audio\": \"valse.wav\"\n } ]"

        errors(message, "autre.mp3", "VALSE.mp3").assertOnly("ligne 3", "« valse.wav »", "audio/", "« VALSE.mp3 »")
        errors(message, "autre.mp3").assertOnly("introuvable")
    }

    @Test
    fun `refuse un nombre secret illisible`() {
        for (value in listOf("\"\"", "\"14 février\"", "\"1,2,3\"", "true")) {
            errors("""[ { "text": "Coucou", "when": $value } ]""").assertOnly("message 1", "« when »")
        }
    }

    @Test
    fun `explique la structure attendue`() {
        errors("""{ "text": "Coucou" }""").assertOnly("ligne 1", "[")
        errors("""[ "Coucou" ]""").assertOnly("message 1", "{ \"text\"")
    }

    @Test
    fun `donne toutes les erreurs en une fois`() {
        assertEquals(3, errors("""[ { "text": "" }, "Coucou", { "text": "a", "audio": "b.mp3" } ]""").size)
    }

    private fun errors(source: String, vararg sounds: String) =
        errorsIn("messages.json", source) { json, place -> checkMessages(json, sounds.toList(), place) }
}
