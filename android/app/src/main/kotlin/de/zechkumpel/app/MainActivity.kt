package de.zechkumpel.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val k = MethodChannel(engine.dartExecutor.binaryMessenger, "zechkumpel/handy")
        kanal = k
        k.setMethodCallHandler { ruf, antwort ->
            when (ruf.method) {
                "auffrischen" -> {
                    Widget.auffrischen(applicationContext)
                    antwort.success(null)
                }
                "anheften" -> antwort.success(anheften(ruf.arguments as String))
                "info" -> antwort.success(info())
                "installieren" -> installieren(File(ruf.arguments as String), antwort)
                "auto" -> {
                    Updater.plane(applicationContext, ruf.argument("an")!!, ruf.argument("basis")!!)
                    antwort.success(null)
                }
                "erlauben" -> {
                    if (Build.VERSION.SDK_INT >= 26) startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                    antwort.success(null)
                }
                else -> antwort.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        kanal = null
        super.cleanUpFlutterEngine(engine)
    }

    override fun onStart() {
        super.onStart()
        Updater.sichtbar = true
    }

    override fun onStop() {
        Updater.sichtbar = false
        super.onStop()
    }

    private fun anheften(art: String): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val m = getSystemService(AppWidgetManager::class.java) ?: return false
        val klasse = Widget.alle[art] ?: return false
        return m.isRequestPinAppWidgetSupported && m.requestPinAppWidget(ComponentName(this, klasse), null, null)
    }

    private fun info(): Map<String, Any?> {
        val p = packageManager.getPackageInfo(packageName, 0)
        return mapOf(
            "version" to p.versionName, "build" to Updater.build(this), "store" to (Updater.quelle(this) == "com.android.vending"),
            "fehlt" to Updater.fehltErlaubnis(this), "ordner" to Updater.ordner(this).path,
        )
    }

    /** Antwortet, sobald Android nachfragt oder ablehnt. Klappt es ohne Rückfrage, startet Android die App neu. */
    private fun installieren(datei: File, antwort: MethodChannel.Result) {
        Updater.antwort = { fehler ->
            runOnUiThread { if (fehler == null) antwort.success(null) else antwort.error("installieren", fehler, null) }
        }
        thread {
            try {
                Updater.installieren(applicationContext, datei)
            } catch (e: Exception) {
                Updater.melde(e.message ?: "Fehler")
            }
        }
    }

    companion object {
        private var kanal: MethodChannel? = null

        fun standGeaendert() {
            kanal?.invokeMethod("geaendert", null)
        }
    }
}
