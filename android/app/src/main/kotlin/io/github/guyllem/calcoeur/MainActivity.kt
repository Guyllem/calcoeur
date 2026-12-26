package io.github.guyllem.calcoeur

import android.app.ActivityManager
import android.graphics.Color
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /**
     * Passe de l'écran de lancement à Flutter sans fondu ni changement de couleur : jusqu'à Android 14, FlutterActivity
     * assombrit la barre d'état.
     */
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.TRANSPARENT
    }

    /** Répond à `AppWindow`. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "calcoeur/window").setMethodCallHandler { call, result ->
            when (call.method) {
                "reserveEdges" -> call.arguments<List<Int>>()!!.let { (top, bottom) -> reserveEdges(top, bottom) }
                "keepAwake" -> window.decorView.keepScreenOn = call.arguments()!!
            }
            result.success(null)
        }
    }

    /** Entre [top] et [bottom], un glissement qui part d'un bord n'est plus un geste retour. */
    private fun reserveEdges(top: Int, bottom: Int) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val screen = window.decorView
        val reach = (EDGE_REACH * resources.displayMetrics.density).toInt()
        screen.systemGestureExclusionRects = listOf(
            Rect(0, top, reach, bottom),
            Rect(screen.width - reach, top, screen.width, bottom),
        )
    }

    /**
     * Laisse Android montrer le vrai nom de l'app parmi les apps récentes. Flutter ne connaît pas celui que Gradle
     * génère et en donnerait un vide ; les couleurs, elles, viennent du thème.
     */
    override fun setTaskDescription(description: ActivityManager.TaskDescription?) {
        if (description?.label != "") super.setTaskDescription(description)
    }

    private companion object {
        /** Largeur du geste retour, même réglé au plus sensible, en dp. */
        const val EDGE_REACH = 64
    }
}
