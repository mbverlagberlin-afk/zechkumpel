package de.zechkumpel.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

abstract class Widget : AppWidgetProvider() {
    abstract fun ansicht(c: Context, s: Stand?): RemoteViews

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        if (ids.isNotEmpty()) m.updateAppWidget(ids, ansicht(c, Stand.laden(c)))
    }

    companion object {
        val alle = mapOf("nocheins" to NochEins::class.java, "deckel" to DeckelWidget::class.java, "karte" to Karte::class.java)

        fun auffrischen(c: Context) {
            val m = AppWidgetManager.getInstance(c) ?: return
            for (k in alle.values) {
                val w = k.getDeclaredConstructor().newInstance()
                w.onUpdate(c, m, m.getAppWidgetIds(ComponentName(c, k)))
            }
        }

        fun app(c: Context): PendingIntent = PendingIntent.getActivity(
            c, 0, Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        /** Die Adresse macht jeden Knopf eindeutig und legt Kneipe und Getränk fest. */
        fun tipp(c: Context, was: String, kneipe: String, getraenk: String?): PendingIntent {
            val uri = Uri.Builder().scheme("zechkumpel").authority(was).appendQueryParameter("k", kneipe)
            if (getraenk != null) uri.appendQueryParameter("g", getraenk)
            return PendingIntent.getBroadcast(
                c, 0, Intent(c, Strich::class.java).setData(uri.build()),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}

/** Nimmt die Tipper auf den Widgets entgegen. */
class Strich : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val u = i.data ?: return
        val k = u.getQueryParameter("k") ?: return
        val g = u.getQueryParameter("g")
        val s = Stand.laden(c) ?: return
        val neu = if (u.authority == "plus") g != null && s.anschreiben(k, g) else s.streichen(k, g)
        Widget.auffrischen(c)
        if (neu) MainActivity.standGeaendert()
    }
}

/** Ein Knopf für das Lieblingsgetränk. */
class NochEins : Widget() {
    override fun ansicht(c: Context, s: Stand?): RemoteViews {
        val v = RemoteViews(c.packageName, R.layout.w_nocheins)
        val d = s?.karte?.firstOrNull()
        val k = s?.kneipeId
        if (d == null || k == null) {
            v.setTextViewText(R.id.titel, "Zechkumpel")
            v.setTextViewText(R.id.unter, "Tippen und Getränk anlegen")
            v.setViewVisibility(R.id.minus, View.GONE)
            v.setViewVisibility(R.id.zahl, View.GONE)
            v.setImageViewResource(R.id.bild, R.drawable.g_bier)
            v.setOnClickPendingIntent(R.id.flaeche, app(c))
            return v
        }
        v.setTextViewText(R.id.titel, d.name)
        v.setTextViewText(R.id.unter, "${Stand.eur(s.summe)}, ${s.name}")
        v.setTextViewText(R.id.zahl, d.anzahl.toString())
        v.setViewVisibility(R.id.zahl, View.VISIBLE)
        v.setViewVisibility(R.id.minus, if (d.anzahl > 0) View.VISIBLE else View.GONE)
        v.setImageViewResource(R.id.bild, Stand.bild(d.name))
        v.setContentDescription(R.id.flaeche, "${d.name} anschreiben, bisher ${d.anzahl}, zusammen ${Stand.eur(s.summe)}")
        v.setContentDescription(R.id.minus, "${d.name}: einen Strich weg")
        v.setOnClickPendingIntent(R.id.flaeche, tipp(c, "plus", k, d.id))
        v.setOnClickPendingIntent(R.id.minus, tipp(c, "minus", k, d.id))
        return v
    }
}

/** Der runde Deckel mit Strichen und Summe, dazu ein Plus. */
class DeckelWidget : Widget() {
    override fun ansicht(c: Context, s: Stand?): RemoteViews {
        val v = RemoteViews(c.packageName, R.layout.w_deckel)
        val k = s?.kneipeId
        val d = s?.karte?.firstOrNull()
        v.setImageViewBitmap(R.id.deckel, Maler(c).deckel(s?.name ?: "Zechkumpel", if (k == null) null else s.summe, s?.striche ?: 0))
        v.setContentDescription(
            R.id.deckel,
            if (k == null) "Zechkumpel öffnen" else "${s.name}, ${Stand.striche(s.striche)}, ${Stand.eur(s.summe)}. App öffnen",
        )
        v.setOnClickPendingIntent(R.id.deckel, app(c))
        v.setViewVisibility(R.id.plus, if (k != null && d != null) View.VISIBLE else View.GONE)
        if (k != null && d != null) {
            v.setContentDescription(R.id.plus, "${d.name} anschreiben")
            v.setOnClickPendingIntent(R.id.plus, tipp(c, "plus", k, d.id))
        }
        return v
    }
}

/** Bis zu vier Getränke auf einen Blick. */
class Karte : Widget() {
    override fun ansicht(c: Context, s: Stand?): RemoteViews {
        val v = RemoteViews(c.packageName, R.layout.w_karte)
        val k = s?.kneipeId
        v.setTextViewText(R.id.kneipe, s?.name ?: "Zechkumpel")
        v.setTextViewText(R.id.summe, if (k == null) "" else Stand.eur(s.summe))
        v.setOnClickPendingIntent(R.id.kopf, app(c))
        val leer = s == null || k == null || s.karte.isEmpty()
        v.setViewVisibility(R.id.leer, if (leer) View.VISIBLE else View.GONE)
        v.setOnClickPendingIntent(R.id.leer, app(c))
        v.setViewVisibility(R.id.zurueck, if (!leer && s!!.striche > 0) View.VISIBLE else View.GONE)
        if (k != null) v.setOnClickPendingIntent(R.id.zurueck, tipp(c, "minus", k, null))
        v.setViewVisibility(R.id.reihe1, if (leer) View.GONE else View.VISIBLE)
        v.setViewVisibility(R.id.reihe2, if (leer || s!!.karte.size < 3) View.GONE else View.VISIBLE)
        v.removeAllViews(R.id.reihe1)
        v.removeAllViews(R.id.reihe2)
        if (!leer) s!!.karte.take(4).forEachIndexed { i, d ->
            val z = RemoteViews(c.packageName, R.layout.w_zelle)
            z.setInt(R.id.zelle, "setBackgroundResource", if (i == 0) R.drawable.w_rot else R.drawable.w_chip)
            val farbe = c.getColor(if (i == 0) R.color.weiss else R.color.tinte)
            for (id in listOf(R.id.titel, R.id.preis, R.id.zahl)) z.setTextColor(id, farbe)
            z.setImageViewResource(R.id.bild, Stand.bild(d.name))
            z.setTextViewText(R.id.titel, d.name)
            z.setTextViewText(R.id.preis, Stand.eur(d.preis))
            z.setTextViewText(R.id.zahl, if (d.anzahl == 0) "" else d.anzahl.toString())
            z.setContentDescription(R.id.zelle, "${d.name} für ${Stand.eur(d.preis)} anschreiben, bisher ${d.anzahl}")
            z.setOnClickPendingIntent(R.id.zelle, tipp(c, "plus", k!!, d.id))
            v.addView(if (i < 2) R.id.reihe1 else R.id.reihe2, z)
        }
        return v
    }
}

/** Zeichnet den Deckel so wie CoasterPainter in lib/look.dart. */
class Maler(private val c: Context) {
    private fun schrift(datei: String, gewicht: Int): Typeface = try {
        val pfad = "flutter_assets/assets/$datei"
        if (Build.VERSION.SDK_INT >= 26) {
            Typeface.Builder(c.assets, pfad).setFontVariationSettings("'wght' $gewicht").build()
        } else {
            Typeface.create(Typeface.createFromAsset(c.assets, pfad), Typeface.BOLD)
        } ?: Typeface.DEFAULT_BOLD
    } catch (_: RuntimeException) {
        Typeface.DEFAULT_BOLD
    }

    fun deckel(name: String, summe: Int?, n: Int): Bitmap {
        val b = Bitmap.createBitmap(420, 420, Bitmap.Config.ARGB_8888)
        val v = Canvas(b)
        v.translate(8f, 4f)
        fun voll(f: Long) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = f.toInt() }
        fun linie(f: Long, w: Float) = voll(f).apply { style = Paint.Style.STROKE; strokeWidth = w; strokeCap = Paint.Cap.ROUND }
        v.drawCircle(204f, 210f, 196f, voll(0x40000000))
        v.drawCircle(200f, 203f, 197f, voll(0xFFCDBFA6))
        v.drawCircle(200f, 198f, 197f, voll(0xFFFBF7EE))
        v.drawCircle(200f, 198f, 142f, voll(0xFFBF1722))
        v.drawCircle(200f, 198f, 133f, linie(0xFFF7B51C, 3f))
        for (seite in listOf(-1, 1)) for (i in 0..3) {
            val grad = 90f + seite * (13 + i * 11)
            val a = grad * PI / 180
            v.save()
            v.translate((200 + 111 * cos(a)).toFloat(), (198 + 111 * sin(a)).toFloat())
            v.rotate(grad + 90 + seite * 24)
            v.drawOval(-10f, -4.5f, 10f, 4.5f, voll(0xFFF7B51C))
            v.restore()
        }
        v.drawCircle(200f, 309f, 5f, voll(0xFFF7B51C))

        val w = min(22.0, 356 / ceil(n / 5.0).coerceAtLeast(1.0))
        val st = w / 6.2
        val stift = linie(0xFF33363D, if (n > 160) 2.5f else 5f)
        fun x(g: Double, r: Double) = (200 + r * cos((g - 90) * PI / 180)).toFloat()
        fun y(g: Double, r: Double) = (198 + r * sin((g - 90) * PI / 180)).toFloat()
        for (i in 0 until n) {
            val g = (i / 5) * w
            val j = i % 5
            val z = ((i * 7919) % 13 - 6) / 13.0
            if (j < 4) {
                val p = g + j * st + z * w / 22
                val q = g + j * st - z * w / 22
                v.drawLine(x(p, 154 + z * 4), y(p, 154 + z * 4), x(q, 186 + z * 5), y(q, 186 + z * 5), stift)
            } else {
                v.drawLine(x(g - st * .9, 158.0), y(g - st * .9, 158.0), x(g + st * 3.9, 183.0), y(g + st * 3.9, 183.0), stift)
            }
        }

        val brau = voll(0xFFFFFFFF).apply { typeface = schrift("GrenzeGotisch.ttf", 700); textAlign = Paint.Align.CENTER }
        val fett = voll(0xFFFFFFFF).apply { typeface = schrift("Figtree.ttf", 800); textAlign = Paint.Align.CENTER }
        fun zeile(t: String, yy: Float, p: Paint, gross: Float, breit: Float) {
            p.textSize = gross
            val m = p.measureText(t)
            if (m > breit) p.textSize = gross * breit / m
            v.drawText(t, 200f, yy, p)
        }
        // Lange Namen auf zwei Zeilen verteilen
        val mitte = name.indices.filter { name[it] == ' ' }.minByOrNull { kotlin.math.abs(it - name.length / 2) }
        if (name.length > 15 && mitte != null) {
            zeile(name.substring(0, mitte), 142f, brau, 36f, 190f)
            zeile(name.substring(mitte + 1), 177f, brau, 36f, 220f)
        } else {
            zeile(name, 165f, brau, 44f, 210f)
        }
        if (summe != null) {
            zeile(Stand.eur(summe), 232f, fett, 56f, 226f)
            zeile(Stand.striche(n), 265f, fett, 24f, 180f)
        } else {
            zeile("Tippen und anfangen", 215f, fett, 24f, 210f)
        }
        return b
    }
}
