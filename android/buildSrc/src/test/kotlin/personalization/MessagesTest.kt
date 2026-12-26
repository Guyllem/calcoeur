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
              { "text": "b", "when": "1 403" },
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
    fun `propose le son qui ne differe que par l'extension`() {
        val message = "[ {\n \"text\": \"Coucou\",\n \"audio\": \"valse.wav\"\n } ]"

        errors(message, "autre.mp3", "VALSE.mp3").assertOnly("ligne 3", "« valse.wav »", "audio/", "« VALSE.mp3 »")
        errors(message, "autre.mp3").assertOnly("introuvable")
    }

    @Test
    fun `reconnait un son malgre la casse et la facon d'ecrire les accents`() {
        fun check(name: String, file: String) = errors("""[ { "text": "Coucou", "audio": "$name" } ]""", file)

        val writings = listOf(
            "Noël.mp3" to "Noël.mp3",
            "Noël.mp3" to "NOËL.MP3",
            "Noël.mp3" to "Noe\u0308l.mp3",
            "Noe\u0308l.mp3" to "Noël.mp3",
            "Dvořák.mp3" to "Dvor\u030ca\u0301k.mp3",
            "Nguyễn.mp3" to "Nguye\u0302\u0303n.mp3",
        )
        for ((name, file) in writings) assertEquals(emptyList(), check(name, file), file)
        check("Песня.mp3", "Город.mp3").assertOnly("introuvable")
        check("οδος μου.mp3", "ΟΔΟΣ ΜΟΥ.mp3").assertOnly("introuvable")
        check("Noel.mp3", "Noël.mp3").assertOnly("introuvable", "« Noël.mp3 »")
    }

    @Test
    fun `refuse un son que les telephones ne lisent pas`() {
        errors("""[ { "text": "Coucou", "audio": "valse.wma" } ]""", "valse.wma").assertOnly("« valse.wma »", ".mp3")
    }

    @Test
    fun `refuse un nombre secret illisible`() {
        for (value in listOf("\"\"", "\"14 février\"", "\"1,2,3\"", "true")) {
            errors("""[ { "text": "Coucou", "when": $value } ]""").assertOnly("message 1", "« when »")
        }
    }

    @Test
    fun `refuse un nombre secret trop grand pour la calculatrice`() {
        assertEquals(emptyList(), errors("""[ { "text": "Coucou", "when": "9e308" } ]"""))
        for (value in listOf("1e309", "-1e400", "\"1E99999999999\"")) {
            errors("""[ { "text": "Coucou", "when": $value } ]""").assertOnly("« when »", "trop grand")
        }
    }

    @Test
    fun `refuse deux messages caches sur le meme nombre`() {
        val messages = """
            [ { "text": "a", "when": "1402" }, { "text": "b", "when": 7 }, { "text": "c", "when": "1 402,0" } ]
        """
        errors(messages).assertOnly("message 3", "message 1", "« when »")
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
