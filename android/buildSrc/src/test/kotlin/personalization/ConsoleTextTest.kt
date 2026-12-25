package personalization

import java.nio.charset.Charset
import kotlin.test.Test
import kotlin.test.assertEquals

class ConsoleTextTest {
    @Test
    fun `sort en UTF-8 meme d'une console configuree autrement`() {
        val text = "À corriger : « été » introuvable, cœur…"

        for (console in listOf(Charsets.UTF_8, Charset.forName("windows-1252"))) {
            val written = text.forConsole(console).toByteArray(console)
            assertEquals(text, written.toString(Charsets.UTF_8))
        }
    }
}
