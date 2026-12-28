package de.zechkumpel.app

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.provider.Settings
import android.view.View
import android.webkit.CookieManager
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient

/**
 * Zeigt das Werbebanner so, wie es auf der Website angelegt ist.
 * Es ist eine kleine Seite von oneberlinmedia.de. Ihre Höhe meldet sie über den Seitentitel.
 */
object AdView {
    private const val HOME = "https://oneberlinmedia.de/"

    /** [height] in dp, 0 wenn nichts zu zeigen ist. Links öffnen nie im Banner, sondern rufen [click]. */
    @SuppressLint("SetJavaScriptEnabled")
    fun web(ctx: Context, page: String, click: () -> Unit, height: (Int) -> Unit): WebView? {
        if (!page.startsWith(HOME)) return null
        // Nur für automatische Tests am Computer: adb shell settings put global holdir_ohne_werbung 1
        if (Settings.Global.getInt(ctx.contentResolver, "holdir_ohne_werbung", 0) == 1) return null
        return try {
            object : WebView(ctx) {
                // Beim Entfernen oder Ersetzen der App wirft die Webansicht hier sonst einen Fehler, der die App beendet.
                override fun onWindowFocusChanged(focus: Boolean) { try { super.onWindowFocusChanged(focus) } catch (_: SecurityException) {} }
            }.apply {
                setBackgroundColor(Color.TRANSPARENT)
                isVerticalScrollBarEnabled = false; isHorizontalScrollBarEnabled = false; overScrollMode = View.OVER_SCROLL_NEVER
                settings.javaScriptEnabled = true
                settings.mediaPlaybackRequiresUserGesture = false
                settings.allowFileAccess = false; settings.allowContentAccess = false
                settings.textZoom = 100
                CookieManager.getInstance().setAcceptThirdPartyCookies(this, false)
                webViewClient = object : WebViewClient() {
                    override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean { if (r.hasGesture()) click(); return true }
                    override fun onReceivedError(v: WebView, r: WebResourceRequest, e: WebResourceError) { if (r.isForMainFrame) height(0) }
                    override fun onReceivedHttpError(v: WebView, r: WebResourceRequest, a: WebResourceResponse) { if (r.isForMainFrame) height(0) }
                    override fun onRenderProcessGone(v: WebView, d: RenderProcessGoneDetail): Boolean { height(0); return true }
                }
                webChromeClient = object : WebChromeClient() {
                    override fun onReceivedTitle(v: WebView, title: String?) {
                        if (title?.startsWith("hoehe:") == true) title.drop(6).toIntOrNull()?.let { height(it.coerceIn(0, 2000)) }
                    }
                }
                loadUrl(page)
            }
        } catch (_: Exception) { null } // Auf manchen Geräten fehlt die Android-Webansicht.
    }
}
