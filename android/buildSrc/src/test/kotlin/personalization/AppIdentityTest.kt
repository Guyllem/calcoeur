package personalization

import kotlin.test.Test
import kotlin.test.assertEquals

class AppIdentityTest {
    @Test
    fun `lit le nom, et garde l'identifiant par defaut s'il est absent`() {
        assertEquals(
            AppIdentity("Léa & Tom", "io.github.guyllem.calcoeur"),
            identity("""{ "name": " Léa & Tom " }"""),
        )
        assertEquals(
            AppIdentity("Tom", "fr.exemple.tom_2"),
            identity("""{ "name": "Tom", "applicationId": "fr.exemple.tom_2" }"""),
        )
    }

    @Test
    fun `refuse un nom absent, vide ou sur plusieurs lignes`() {
        errors("{}").assertOnly("app.json, ligne 1", "« name »")
        errors("""{ "name": " " }""").assertOnly("« name »", "vide")
        errors("""{ "name": "Léa\nTom" }""").assertOnly("« name »", "ligne")
        errors("""{ "nom": "Léa" }""").assertOnly("« nom »", "« name »")
    }

    @Test
    fun `explique le format d'un identifiant mal forme`() {
        for (id in listOf("calculatrice", "fr.exemple.2024", "fr.léa.tom", "fr..tom", "fr.mon-app", "fr.exemple.")) {
            errors("{ \"name\": \"Léa\",\n\"applicationId\": \"$id\" }").assertOnly("ligne 2", "« $id »", "fr.exemple.camille")
        }
    }

    @Test
    fun `remplace par defaut ce qui est inutilisable`() {
        val default = AppIdentity("Calcœur", "io.github.guyllem.calcoeur")

        assertEquals(default, identity("[]"))
        assertEquals(default, identity("""{ "name": "", "applicationId": "x" }"""))
    }

    private fun identity(source: String) = readIdentity(parseJson(source), Place("app.json", Report()))

    private fun errors(source: String) = errorsIn("app.json", source, ::readIdentity)
}
