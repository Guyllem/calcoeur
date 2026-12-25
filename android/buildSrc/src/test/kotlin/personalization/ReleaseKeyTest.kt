package personalization

import java.io.File
import kotlin.io.path.createTempDirectory
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import org.gradle.api.GradleException

class ReleaseKeyTest {
    private val folder = createTempDirectory("key").toFile()
    private val properties = folder.resolve("key.properties")

    @AfterTest
    fun cleanUp() {
        folder.deleteRecursively()
    }

    @Test
    fun `sans key_properties, il n'y a pas de cle`() {
        assertNull(ReleaseKey.from(properties))
    }

    @Test
    fun `cherche le fichier de cle a cote de key_properties`() {
        createKeyStore()
        describe("cadeau.jks", "secret", "cadeau", "secret")

        val key = assertNotNull(ReleaseKey.from(properties))

        assertEquals(folder.resolve("cadeau.jks"), key.storeFile)
        assertEquals(listOf("secret", "cadeau", "secret"), listOf(key.storePassword, key.alias, key.keyPassword))
    }

    @Test
    fun `repere un key_properties mal nomme`() {
        folder.resolve("key.properties.txt").writeText("storeFile=cadeau.jks")
        assertProblem("key.properties.txt", "renommez")
    }

    @Test
    fun `tolere une marque d'ordre`() {
        createKeyStore()
        describe("cadeau.jks", "secret", "cadeau", "secret")
        properties.writeText("\uFEFF" + properties.readText())
        assertNotNull(ReleaseKey.from(properties))
    }

    @Test
    fun `dit quelle cle signe l'app`() {
        createKeyStore()
        describe("cadeau.jks", "secret", "cadeau", "secret")
        assertContains(ReleaseKey.describe(ReleaseKey.from(properties)), "votre clé « cadeau »")
        assertContains(ReleaseKey.describe(null), "clé de test")
    }

    @Test
    fun `nomme tout ce qui manque`() {
        properties.writeText("storeFile=cadeau.jks\nstorePassword=\nkeyAlias=cadeau\n")

        assertProblem("storePassword", "keyPassword")
    }

    @Test
    fun `explique un fichier de cle introuvable`() {
        describe("absent.jks", "secret", "cadeau", "secret")
        assertProblem("absent.jks", "introuvable")

        describe("C:\\Users\\lea\\cadeau.jks", "secret", "cadeau", "secret")
        assertProblem("« / »")

        describe("C:\\users\\lea\\cadeau.jks", "secret", "cadeau", "secret")
        assertProblem("« / »")
    }

    @Test
    fun `verifie les mots de passe et l'alias avant de construire`() {
        createKeyStore()

        describe("cadeau.jks", "faux", "cadeau", "faux")
        assertProblem("storePassword")

        describe("cadeau.jks", "secret", "autre", "secret")
        assertProblem("« autre »", "cadeau")
    }

    private fun assertProblem(vararg excerpts: String) {
        val message = assertFailsWith<GradleException> { ReleaseKey.from(properties) }.message!!
        for (excerpt in listOf("key.properties", *excerpts)) assertContains(message, excerpt)
    }

    private fun describe(storeFile: String, storePassword: String, alias: String, keyPassword: String) {
        properties.writeText(
            "storeFile=$storeFile\nstorePassword=$storePassword\nkeyAlias=$alias\nkeyPassword=$keyPassword\n",
        )
    }

    private fun createKeyStore() {
        val keytool = File(System.getProperty("java.home"), "bin/keytool").path
        val command = "$keytool|-genkeypair|-keystore|cadeau.jks|-storepass|secret|-alias|cadeau|-dname|CN=Test|-keyalg|EC"
        ProcessBuilder(command.split("|")).directory(folder).start().waitFor()
    }
}
