package personalization

/** Nom affiché et identité Android de l'app. */
internal data class AppIdentity(
    val name: String = "Calcœur",
    val applicationId: String = "io.github.guyllem.calcoeur",
)

private val APPLICATION_ID = Regex("[a-zA-Z][a-zA-Z0-9_]*(\\.[a-zA-Z][a-zA-Z0-9_]*)+")

/** Lit le contenu de `app.json` ; un champ absent ou refusé garde sa valeur par défaut. */
internal fun readIdentity(json: JsonValue, place: Place): AppIdentity {
    val default = AppIdentity()
    val app = Fields.of(json, place, """{ "name": "Pour Camille" }""", "name", "applicationId") ?: return default

    val name = app.requiredText("name")
    val isOneLine = name != null && name.none(Char::isISOControl)
    if (name != null && !isOneLine) app.error("« name » doit tenir sur une seule ligne", field = "name")

    val id = app.text("applicationId")
    val isValidId = id != null && APPLICATION_ID.matches(id)
    if (id != null && !isValidId) {
        app.error(
            "« $id » n'est pas un « applicationId » valide. Il faut au moins deux mots séparés par des points, " +
                "chacun commençant par une lettre, sans accent, espace ni tiret : fr.exemple.camille",
            field = "applicationId",
        )
    }
    return AppIdentity(
        name = if (isOneLine) name else default.name,
        applicationId = if (isValidId) id else default.applicationId,
    )
}
