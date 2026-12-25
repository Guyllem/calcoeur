plugins {
    `kotlin-dsl`
}

dependencies {
    // Même version que dans ../settings.gradle.kts, qui fournit le plugin Android à l'exécution.
    compileOnly("com.android.tools.build:gradle-api:9.1.1")
    testImplementation(kotlin("test"))
}

gradlePlugin {
    plugins.register("personalization") {
        id = "calcoeur.personalization"
        implementationClass = "personalization.PersonalizationPlugin"
    }
}

tasks.test {
    useJUnitPlatform()
}
