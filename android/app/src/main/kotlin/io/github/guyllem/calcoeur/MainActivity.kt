package io.github.guyllem.calcoeur

import android.graphics.Color
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    /** Passe de l'écran de lancement à Flutter sans fondu ni changement de couleur. */
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
        // Jusqu'à Android 14, FlutterActivity assombrit la barre d'état.
        window.statusBarColor = Color.TRANSPARENT
    }
}
