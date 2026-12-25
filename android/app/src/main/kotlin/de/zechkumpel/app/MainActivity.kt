package de.zechkumpel.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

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
                "installieren" -> try {
                    installieren(File(ruf.arguments as String))
                    antwort.success(null)
                } catch (e: Exception) {
                    antwort.error("installieren", e.message, null)
                }
                else -> antwort.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        kanal = null
        super.cleanUpFlutterEngine(engine)
    }

    private fun anheften(art: String): Boolean {
        if (Build.VERSION.SDK_INT < 26) return false
        val m = getSystemService(AppWidgetManager::class.java) ?: return false
        val klasse = Widget.alle[art] ?: return false
        return m.isRequestPinAppWidgetSupported && m.requestPinAppWidget(ComponentName(this, klasse), null, null)
    }

    private fun info(): Map<String, Any?> {
        val p = packageManager.getPackageInfo(packageName, 0)
        val quelle = try {
            if (Build.VERSION.SDK_INT >= 30) packageManager.getInstallSourceInfo(packageName).installingPackageName
            else @Suppress("DEPRECATION") packageManager.getInstallerPackageName(packageName)
        } catch (_: Exception) {
            null
        }
        val build = if (Build.VERSION.SDK_INT >= 28) p.longVersionCode.toInt() else @Suppress("DEPRECATION") p.versionCode
        val ordner = File(cacheDir, "updates").apply { mkdirs() }
        return mapOf("version" to p.versionName, "build" to build, "store" to (quelle == "com.android.vending"), "ordner" to ordner.path)
    }

    /** Übergibt die geladene Datei an Android. Android prüft selbst, ob sie zur installierten App passt, und fragt nach. */
    private fun installieren(datei: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", datei)
        startActivity(
            Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }

    companion object {
        private var kanal: MethodChannel? = null

        fun standGeaendert() {
            kanal?.invokeMethod("geaendert", null)
        }
    }
}
