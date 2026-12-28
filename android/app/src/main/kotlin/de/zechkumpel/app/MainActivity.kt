package de.zechkumpel.app

import android.appwidget.AppWidgetManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        engine.platformViewsController.registry.registerViewFactory("zechkumpel/banner", BannerFabrik(engine.dartExecutor.binaryMessenger))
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
                "oeffnen" -> {
                    oeffnen(ruf.arguments as String)
                    antwort.success(null)
                }
                "werbefenster" -> {
                    AdView.window(this, JSONObject(ruf.arguments as String), ::oeffnen, ::zaehlen)
                    antwort.success(null)
                }
                else -> if (!Updater.ruf(this, ruf, antwort)) antwort.notImplemented()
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

    private fun oeffnen(url: String) {
        val seite = Uri.parse(url)
        if (seite.scheme == "https") try { startActivity(Intent(Intent.ACTION_VIEW, seite)) } catch (_: ActivityNotFoundException) {}
    }

    /** Einblendung eines Fensters. Übertragen wird nur die Nummer der Werbung. */
    private fun zaehlen(nr: Int) {
        Thread {
            try {
                val c = URL("https://oneberlinmedia.de/wp-json/onestream/v1/hit").openConnection() as HttpURLConnection
                c.connectTimeout = 10000; c.readTimeout = 10000; c.doOutput = true
                c.setRequestProperty("Content-Type", "application/json")
                c.outputStream.use { it.write("{\"kind\":\"view\",\"id\":$nr}".toByteArray()) }
                c.responseCode; c.disconnect()
            } catch (_: Exception) {}
        }.start()
    }

    private fun anheften(art: String): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val m = getSystemService(AppWidgetManager::class.java) ?: return false
        val klasse = Widget.alle[art] ?: return false
        return m.isRequestPinAppWidgetSupported && m.requestPinAppWidget(ComponentName(this, klasse), null, null)
    }

    private fun info(): Map<String, Any?> =
        mapOf("version" to packageManager.getPackageInfo(packageName, 0).versionName, "build" to bauNummer(this)) + Updater.info(this)

    companion object {
        private var kanal: MethodChannel? = null

        fun standGeaendert() {
            kanal?.invokeMethod("geaendert", null)
        }
    }
}

fun bauNummer(c: Context): Int {
    val p = c.packageManager.getPackageInfo(c.packageName, 0)
    return if (Build.VERSION.SDK_INT >= 28) p.longVersionCode.toInt() else @Suppress("DEPRECATION") p.versionCode
}
