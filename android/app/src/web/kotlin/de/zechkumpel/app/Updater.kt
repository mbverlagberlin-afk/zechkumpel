package de.zechkumpel.app

import android.app.Activity
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import kotlin.concurrent.thread

/** Spielt neue Fassungen ein. Ab Android 12 geht das ohne Rückfrage, sobald man es Zechkumpel einmal erlaubt hat. */
object Updater {
    private const val JOB = 1
    private const val STORE = "de.onemultimedia.holdirapps"

    /** Ein Update beendet die App, deshalb nie im Hintergrund, während jemand anschreibt. */
    @Volatile var sichtbar = false

    /** Wartet auf die erste Antwort von Android. null heißt: Es läuft. */
    @Volatile var antwort: ((String?) -> Unit)? = null

    fun info(c: Context) = mapOf("store" to (quelle(c) == "com.android.vending"), "fehlt" to fehltErlaubnis(c), "ordner" to ordner(c).path)

    /** Aufrufe aus der App. false heißt: gehört nicht zu den Updates. */
    fun ruf(a: Activity, ruf: MethodCall, r: MethodChannel.Result): Boolean {
        when (ruf.method) {
            "installieren" -> {
                // Antwortet, sobald Android nachfragt oder ablehnt. Klappt es ohne Rückfrage, startet Android die App neu.
                antwort = { fehler -> a.runOnUiThread { if (fehler == null) r.success(null) else r.error("installieren", fehler, null) } }
                val datei = File(ruf.arguments as String)
                thread {
                    try {
                        installieren(a.applicationContext, datei)
                    } catch (e: Exception) {
                        melde(e.message ?: "Fehler")
                    }
                }
            }
            "auto" -> {
                plane(a.applicationContext, ruf.argument("an")!!, ruf.argument("basis")!!)
                r.success(null)
            }
            "erlauben" -> {
                if (Build.VERSION.SDK_INT >= 26) a.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${a.packageName}")))
                r.success(null)
            }
            else -> return false
        }
        return true
    }

    private fun werte(c: Context) = c.getSharedPreferences("updates", Context.MODE_PRIVATE)

    fun quelle(c: Context): String? = try {
        if (Build.VERSION.SDK_INT >= 30) c.packageManager.getInstallSourceInfo(c.packageName).installingPackageName
        else @Suppress("DEPRECATION") c.packageManager.getInstallerPackageName(c.packageName)
    } catch (_: Exception) {
        null
    }

    /** Apps aus einem Store hält der Store aktuell. */
    private fun selbst(c: Context) = Build.VERSION.SDK_INT >= 31 && quelle(c).let { it != "com.android.vending" && it != STORE }

    fun erlaubt(c: Context) = Build.VERSION.SDK_INT < 26 || c.packageManager.canRequestPackageInstalls()

    /** Könnte sich die App von selbst aktualisieren, wenn man es ihr einmal erlaubt? */
    fun fehltErlaubnis(c: Context) = selbst(c) && !erlaubt(c)

    fun plane(c: Context, an: Boolean, basis: String) {
        werte(c).edit().putString("basis", basis).apply()
        val s = c.getSystemService(JobScheduler::class.java)
        if (!an || Build.VERSION.SDK_INT < 31) return s.cancel(JOB)
        // Ein laufender Auftrag bricht ab, wenn man ihn neu plant
        if (s.getPendingJob(JOB) != null) return
        s.schedule(
            JobInfo.Builder(JOB, ComponentName(c, UpdateDienst::class.java)).setPeriodic(12 * 3600_000L)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_UNMETERED).setRequiresBatteryNotLow(true).setPersisted(true).build(),
        )
    }

    /** Läuft im Hintergrund: suchen, laden, prüfen, einspielen. */
    fun vonSelbst(c: Context, weiter: () -> Boolean) {
        val basis = werte(c).getString("basis", null) ?: return
        if (!selbst(c) || !erlaubt(c) || sichtbar) return
        val j = JSONObject(oeffne(basis + "version.json").use { it.inputStream.readBytes().decodeToString() })
        val url = j.getString("apk")
        if (j.getInt("build") <= bauNummer(c)) return
        if (!url.startsWith(basis)) throw IOException("fremde Adresse")
        val datei = File(ordner(c), "Zechkumpel-still.apk")
        try {
            val summe = MessageDigest.getInstance("SHA-256")
            oeffne(url).use { v ->
                datei.outputStream().use { aus ->
                    val b = ByteArray(65536)
                    while (true) {
                        val n = v.inputStream.read(b)
                        if (n < 0) break
                        if (!weiter()) return
                        summe.update(b, 0, n)
                        aus.write(b, 0, n)
                    }
                }
            }
            if (summe.digest().joinToString("") { "%02x".format(it) } != j.getString("sha256").lowercase()) throw IOException("Prüfsumme")
            if (sichtbar || !weiter()) return
            antwort = null
            installieren(c, datei)
        } finally {
            datei.delete()
        }
    }

    fun ordner(c: Context) = File(c.cacheDir, "updates").apply { mkdirs() }

    private class Verbindung(val v: HttpURLConnection) : AutoCloseable {
        val inputStream get() = v.inputStream
        override fun close() = v.disconnect()
    }

    private fun oeffne(url: String): Verbindung {
        val v = URL(url).openConnection() as HttpURLConnection
        v.connectTimeout = 15000
        v.readTimeout = 30000
        if (v.responseCode != 200) throw IOException("HTTP ${v.responseCode}".also { v.disconnect() })
        return Verbindung(v)
    }

    /** Übergibt die Datei an Android. Android prüft Paketname und Signatur und nimmt nur echte Updates an. */
    fun installieren(c: Context, datei: File) {
        val pi = c.packageManager.packageInstaller
        val p = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        p.setAppPackageName(c.packageName)
        p.setSize(datei.length())
        if (Build.VERSION.SDK_INT >= 31) p.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        val nr = pi.createSession(p)
        try {
            pi.openSession(nr).use { s ->
                s.openWrite("app.apk", 0, datei.length()).use { aus ->
                    datei.inputStream().use { it.copyTo(aus) }
                    s.fsync(aus)
                }
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
                s.commit(PendingIntent.getBroadcast(c, nr, Intent(c, UpdateEmpfaenger::class.java), flags).intentSender)
            }
        } catch (e: Exception) {
            try { pi.abandonSession(nr) } catch (_: Exception) {}
            throw e
        }
    }

    fun melde(fehler: String?) {
        antwort?.invoke(fehler)
        antwort = null
    }
}

class UpdateDienst : JobService() {
    @Volatile private var laeuft = false

    override fun onStartJob(p: JobParameters): Boolean {
        laeuft = true
        thread {
            try {
                Updater.vonSelbst(applicationContext) { laeuft }
            } catch (e: Exception) {
                Log.w("Zechkumpel", "Update", e) // beim nächsten Mal wieder
            }
            if (laeuft) jobFinished(p, false)
        }
        return true
    }

    override fun onStopJob(p: JobParameters): Boolean {
        laeuft = false
        return true
    }
}

/** Nimmt entgegen, was Android zur Installation meldet. */
class UpdateEmpfaenger : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        when (i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION") val frage = i.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (Updater.sichtbar && frage != null) {
                    c.startActivity(frage.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    Updater.melde(null)
                } else {
                    // Im Hintergrund wird niemand gefragt. Die App meldet das Update beim nächsten Öffnen.
                    Log.i("Zechkumpel", "Android möchte eine Bestätigung, Update wartet")
                    try { c.packageManager.packageInstaller.abandonSession(i.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)) } catch (_: Exception) {}
                    Updater.melde("unterbrochen")
                }
            }
            PackageInstaller.STATUS_SUCCESS -> Updater.melde(null)
            else -> Updater.melde(i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "abgelehnt")
        }
    }
}
