package personalization

import java.io.File
import java.io.IOException
import java.security.KeyStore
import java.security.KeyStoreException
import java.security.UnrecoverableKeyException
import java.util.Properties
import org.gradle.api.GradleException

/** Clé qui signe l'app offerte, décrite par `android/key.properties`. */
class ReleaseKey private constructor(
    val storeFile: File,
    val storePassword: String,
    val alias: String,
    val keyPassword: String,
) {
    /** Essaie la clé tout de suite : sinon, une erreur n'apparaîtrait qu'à la toute fin de la construction. */
    private fun verify() {
        val keyStore = try {
            KeyStore.getInstance(storeFile, storePassword.toCharArray())
        } catch (_: IOException) {
            fail("« storePassword » n'est pas le mot de passe de « ${storeFile.name} »")
        } catch (_: KeyStoreException) {
            fail("« ${storeFile.name} » n'est pas un fichier de clé")
        }
        if (!keyStore.isKeyEntry(alias)) {
            val aliases = keyStore.aliases().toList().joinToString()
            fail("la clé « $alias » n'existe pas dans « ${storeFile.name} », qui contient : $aliases")
        }
        try {
            keyStore.getKey(alias, keyPassword.toCharArray())
        } catch (_: UnrecoverableKeyException) {
            fail("« keyPassword » n'est pas le mot de passe de la clé « $alias »")
        }
    }

    companion object {
        private val FIELDS = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")

        /** Dit quelle clé signe l'app : une erreur ne se verrait qu'à la mise à jour, des mois plus tard. */
        fun describe(key: ReleaseKey?): String = when (key) {
            null -> "App signée avec la clé de test de cet ordinateur : elle seule pourra la mettre à jour."
            else -> "App signée avec votre clé « ${key.alias} » : elle seule pourra la mettre à jour."
        }.forConsole()

        /** Lit la clé décrite par [properties], ou rend `null` si ce fichier n'existe pas. */
        fun from(properties: File): ReleaseKey? {
            if (!properties.isFile) {
                val misnamed = properties.absoluteFile.parentFile.list().orEmpty().find { it.startsWith(properties.name) }
                if (misnamed != null) fail("renommez « $misnamed » en ${properties.name}. $HIDDEN_EXTENSIONS")
                return null
            }
            val values = Properties()
            try {
                values.load(properties.readText().removePrefix("\uFEFF").reader())
            } catch (_: IllegalArgumentException) {
                fail("écrivez les chemins avec des « / » plutôt que des « \\ »")
            }
            val missing = FIELDS.filter { values.getProperty(it).isNullOrBlank() }
            if (missing.isNotEmpty()) fail("il manque ${missing.joinToString()}")

            val (path, storePassword, alias, keyPassword) = FIELDS.map(values::getProperty)
            val storeFile = properties.resolveSibling(path.trim())
            if (!storeFile.isFile) {
                fail("fichier de clé introuvable : $storeFile. Écrivez son chemin avec des « / », même sous Windows")
            }
            return ReleaseKey(storeFile, storePassword, alias.trim(), keyPassword).apply { verify() }
        }

        private fun fail(problem: String): Nothing =
            throw GradleException("android/key.properties : $problem".forConsole())
    }
}
