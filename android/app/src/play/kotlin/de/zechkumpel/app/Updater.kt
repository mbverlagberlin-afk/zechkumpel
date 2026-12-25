package de.zechkumpel.app

import android.app.Activity
import android.content.Context
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Fassung für den Play Store: Die App sucht selbst nach Updates, geladen und installiert wird über Googles eigene Update-Funktion. */
object Updater {
    var sichtbar = false

    fun info(c: Context) = mapOf("store" to true, "fehlt" to false, "ordner" to c.cacheDir.path)

    /** "playUpdate" antwortet mit true, wenn es etwas Neues gibt. Dann öffnet sich Googles Update-Fenster. */
    fun ruf(a: Activity, ruf: MethodCall, r: MethodChannel.Result): Boolean {
        if (ruf.method != "playUpdate") return false
        val m = AppUpdateManagerFactory.create(a)
        m.appUpdateInfo.addOnSuccessListener { i ->
            val neu = i.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE ||
                i.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS
            if (neu) m.startUpdateFlow(i, a, AppUpdateOptions.defaultOptions(AppUpdateType.IMMEDIATE))
            r.success(neu)
        }.addOnFailureListener { r.error("playUpdate", it.message, null) }
        return true
    }
}
