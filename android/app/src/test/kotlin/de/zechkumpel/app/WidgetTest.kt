package de.zechkumpel.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35], qualifiers = "w400dp-h800dp-xhdpi")
class WidgetTest {
    private val c: Context get() = RuntimeEnvironment.getApplication()
    private val prefs get() = c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    private val stand get() = JSONObject(prefs.getString("flutter.stand-1", null)!!)

    private fun fuellen() {
        prefs.edit().putString(
            "flutter.stand-1",
            """{"places":[{"id":"x","name":"Andere","fav":null,"drinks":[],"lat":null,"lon":null},
            {"id":"a","name":"Zur alten Linde","fav":"2","lat":52.5,"lon":13,"drinks":[{"id":"1","name":"Kurzer","price":300},
            {"id":"2","name":"Pils 0,5","price":480},{"id":"3","name":"Weizen 0,5","price":520},{"id":"4","name":"Currywurst","price":650},{"id":"5","name":"Cola","price":310}]}],
            "deckel":[{"id":"alt","place":"a","name":"Zur alten Linde","opened":1,"closed":2,"tip":0,"split":1,"items":[]}],"current":"a"}""",
        ).commit()
    }

    private fun widget(k: Class<out Widget>, layout: Int): () -> View {
        val m = shadowOf(AppWidgetManager.getInstance(c))
        m.setAlwaysRecreateViewsDuringUpdate(true)
        val id = m.createWidget(k, layout)
        return { m.getViewFor(id) }
    }

    private fun ansicht(w: Widget, dx: Int, dy: Int): View {
        val f = FrameLayout(c)
        f.addView(w.ansicht(c, Stand.laden(c)).apply(c, f))
        val px = c.resources.displayMetrics.density
        f.measure(View.MeasureSpec.makeMeasureSpec((dx * px).toInt(), View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec((dy * px).toInt(), View.MeasureSpec.EXACTLY))
        f.layout(0, 0, f.measuredWidth, f.measuredHeight)
        return f
    }

    private fun tippen(v: View, id: Int) {
        assertTrue(v.findViewById<View>(id).performClick())
        shadowOf(android.os.Looper.getMainLooper()).idle()
    }

    private fun bild(v: View, name: String) {
        val ordner = System.getenv("WIDGET_BILDER") ?: return
        val b = Bitmap.createBitmap(v.width, v.height, Bitmap.Config.ARGB_8888)
        v.draw(Canvas(b))
        File(ordner, "$name.png").outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    fun nochEinsSchreibtAnUndStreicht() {
        fuellen()
        val angeheftet = widget(NochEins::class.java, R.layout.w_nocheins)
        repeat(6) { tippen(ansicht(NochEins(), 230, 72), R.id.flaeche) }
        assertEquals(6, Stand.laden(c)!!.striche)
        tippen(ansicht(NochEins(), 230, 72), R.id.minus)
        val s = Stand.laden(c)!!
        assertEquals(5, s.striche)
        assertEquals(2400, s.summe)
        val v = ansicht(NochEins(), 230, 72)
        assertEquals("5", v.findViewById<TextView>(R.id.zahl).text.toString())
        // auch das Widget auf dem Startbildschirm hat den neuen Stand
        assertEquals("5", angeheftet().findViewById<TextView>(R.id.zahl).text.toString())
        bild(v, "nocheins")
        // Form, die lib/store.dart liest; der alte Deckel bleibt unberührt
        val d = stand.getJSONArray("deckel")
        assertEquals(2, d.length())
        assertEquals(0, d.getJSONObject(0).getJSONArray("items").length())
        val neu = d.getJSONObject(1)
        assertTrue(neu.isNull("closed"))
        assertEquals(1, neu.getInt("split"))
        assertEquals("2", neu.getJSONArray("items").getJSONObject(0).getString("drink"))
        assertEquals("a", stand.getString("current"))
        System.getenv("WIDGET_BILDER")?.let { File(it, "stand.json").writeText(stand.toString()) }
    }

    @Test
    fun karteTrifftDasRichtigeGetraenk() {
        fuellen()
        val s = Stand.laden(c)!!
        assertEquals(listOf("Pils 0,5", "Kurzer", "Weizen 0,5", "Currywurst", "Cola"), s.karte.map { it.name })
        fun zelle(i: Int): View {
            val v = ansicht(Karte(), 330, 170)
            val r = v.findViewById<android.view.ViewGroup>(if (i < 2) R.id.reihe1 else R.id.reihe2)
            return r.getChildAt(i % 2)
        }
        for (i in listOf(0, 0, 0, 1, 3, 2)) tippen(zelle(i), R.id.zelle)
        assertEquals(3 * 480 + 300 + 650 + 520, Stand.laden(c)!!.summe)
        tippen(ansicht(Karte(), 330, 170), R.id.zurueck)
        assertEquals(3 * 480 + 300 + 650, Stand.laden(c)!!.summe)
        bild(ansicht(Karte(), 330, 170), "karte")
        bild(ansicht(DeckelWidget(), 170, 170), "deckel")
    }

    @Test
    @Config(qualifiers = "w400dp-h800dp-night-xhdpi")
    fun nachts() {
        fuellen()
        tippen(ansicht(DeckelWidget(), 170, 170), R.id.plus)
        assertEquals(480, Stand.laden(c)!!.summe)
        bild(ansicht(Karte(), 330, 170), "karte-nacht")
    }

    @Test
    @Config(sdk = [24, 28])
    fun alteGeraeteUndLeererStand() {
        for (w in listOf(NochEins(), DeckelWidget(), Karte())) ansicht(w, 300, 160)
        fuellen()
        for (w in listOf(NochEins(), DeckelWidget(), Karte())) ansicht(w, 300, 160)
        Widget.auffrischen(c)
    }

    @Test
    fun unlesbarerStandBleibtUnberuehrt() {
        prefs.edit().putString("flutter.stand-1", "{kaputt").commit()
        assertNull(Stand.laden(c))
        ansicht(Karte(), 330, 170)
        c.sendBroadcast(android.content.Intent(c, Strich::class.java).setData(android.net.Uri.parse("zechkumpel://plus?k=a&g=1")))
        shadowOf(android.os.Looper.getMainLooper()).idle()
        assertEquals("{kaputt", prefs.getString("flutter.stand-1", null))
    }

    @Test
    fun geld() {
        assertEquals("1.234,56\u00a0€", Stand.eur(123456))
        assertEquals("0,05\u00a0€", Stand.eur(5))
    }
}
