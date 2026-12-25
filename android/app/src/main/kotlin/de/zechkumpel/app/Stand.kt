package de.zechkumpel.app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** Derselbe gespeicherte Stand, den auch die App benutzt (siehe lib/store.dart). */
class Stand private constructor(private val context: Context, private val json: JSONObject) {
    class Getraenk(val id: String, val name: String, val preis: Int, val anzahl: Int)

    private fun JSONArray.objekte() = (0 until length()).map { getJSONObject(it) }
    private val kneipen get() = json.getJSONArray("places").objekte()
    private val deckel get() = json.getJSONArray("deckel")

    private val kneipe: JSONObject? =
        kneipen.firstOrNull { !json.isNull("current") && it.getString("id") == json.getString("current") }
            ?: kneipen.firstOrNull()
    private val offen: JSONObject? = kneipe?.let { offenerDeckel(it.getString("id")) }
    private val posten = offen?.getJSONArray("items")?.objekte() ?: emptyList()

    val kneipeId get() = kneipe?.getString("id")
    val name get() = kneipe?.getString("name")
    val striche get() = posten.size
    val summe get() = posten.sumOf { it.getInt("price") }

    /** Lieblingsgetränk zuerst, dann die Karte in ihrer Reihenfolge. */
    val karte: List<Getraenk> = kneipe?.let { k ->
        val fav = if (k.isNull("fav")) null else k.getString("fav")
        k.getJSONArray("drinks").objekte().sortedByDescending { it.getString("id") == fav }.map { d ->
            val id = d.getString("id")
            Getraenk(id, d.getString("name"), d.getInt("price"), posten.count { it.getString("drink") == id })
        }
    } ?: emptyList()

    private fun offenerDeckel(kneipe: String) =
        deckel.objekte().firstOrNull { it.getString("place") == kneipe && it.isNull("closed") }

    private fun sichern() {
        context.getSharedPreferences(DATEI, Context.MODE_PRIVATE).edit().putString(KEY, json.toString()).commit()
    }

    fun anschreiben(kneipeId: String, getraenkId: String): Boolean {
        val k = kneipen.firstOrNull { it.getString("id") == kneipeId } ?: return false
        val d = k.getJSONArray("drinks").objekte().firstOrNull { it.getString("id") == getraenkId } ?: return false
        val jetzt = System.currentTimeMillis()
        val t = offenerDeckel(kneipeId) ?: JSONObject()
            .put("id", "w" + jetzt.toString(36) + (0..999999).random().toString(36))
            .put("place", kneipeId).put("name", k.getString("name")).put("opened", jetzt)
            .put("closed", JSONObject.NULL).put("tip", 0).put("split", 1).put("items", JSONArray())
            .also { deckel.put(it) }
        val items = t.getJSONArray("items")
        if (items.length() == 0) t.put("opened", jetzt)
        items.put(
            JSONObject().put("drink", getraenkId).put("name", d.getString("name"))
                .put("price", d.getInt("price")).put("at", jetzt),
        )
        sichern()
        return true
    }

    /** Nimmt den letzten Strich weg, auf Wunsch nur von einem bestimmten Getränk. */
    fun streichen(kneipeId: String, getraenkId: String?): Boolean {
        val items = offenerDeckel(kneipeId)?.getJSONArray("items") ?: return false
        val i = items.objekte().indexOfLast { getraenkId == null || it.getString("drink") == getraenkId }
        if (i < 0) return false
        items.remove(i)
        sichern()
        return true
    }

    companion object {
        const val DATEI = "FlutterSharedPreferences"
        const val KEY = "flutter.stand-1"

        /** null, wenn der Stand unlesbar ist: dann rührt ihn das Widget nicht an. */
        fun laden(context: Context): Stand? = try {
            val roh = context.getSharedPreferences(DATEI, Context.MODE_PRIVATE).getString(KEY, null)
            Stand(context, JSONObject(roh ?: """{"places":[],"deckel":[],"current":null}"""))
        } catch (_: Exception) {
            null
        }

        fun eur(cent: Int): String {
            val euro = (cent / 100).toString().reversed().chunked(3).joinToString(".").reversed()
            return "$euro,${(cent % 100).toString().padStart(2, '0')}\u00a0€"
        }

        fun striche(n: Int) = if (n == 0) "Noch kein Strich" else if (n == 1) "1 Strich" else "$n Striche"

        fun bild(name: String): Int {
            val n = name.lowercase()
            fun h(r: String) = Regex(r).containsMatchIn(n)
            return when {
                h("schnaps|korn|kurz|shot|obstler|jäger|wodka|vodka|rum\\b|whisk|kümmel|ouzo|grappa|likör|weinbrand") -> R.drawable.g_kurz
                h("cola|wasser|saft|limo|fanta|sprite|apfelschorle|tonic|mate") -> R.drawable.g_soft
                h("wein|sekt|prosecco|riesling|aperol|spritz|schorle") -> R.drawable.g_wein
                h("kaffee|espresso|cappu|\\btee|kakao") -> R.drawable.g_tasse
                h("pommes|wurst|schnitzel|burger|brez|suppe|salat|pizza|essen|toast|flamm|bulette|frika|nüsse") -> R.drawable.g_teller
                h("weizen|weiß|weiss|hefe") -> R.drawable.g_weizen
                else -> R.drawable.g_bier
            }
        }
    }
}
