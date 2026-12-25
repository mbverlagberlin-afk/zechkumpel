package de.zechkumpel.app

import android.app.Activity
import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Fassung für den Play Store: Google erlaubt dort keine eigenen Updates, die kommen vom Play Store selbst. */
object Updater {
    var sichtbar = false

    fun info(c: Context) = mapOf("store" to true, "fehlt" to false, "ordner" to c.cacheDir.path)

    fun ruf(a: Activity, ruf: MethodCall, r: MethodChannel.Result) = false
}
