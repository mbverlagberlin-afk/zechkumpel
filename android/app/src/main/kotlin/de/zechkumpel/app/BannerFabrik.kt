package de.zechkumpel.app

import android.content.Context
import android.view.View
import android.webkit.WebView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Bannerplatz für die Flutter-Oberfläche. Höhe und Tippen gehen über einen Kanal je Platz zurück. */
class BannerFabrik(private val bote: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val k = MethodChannel(bote, "zechkumpel/banner/$viewId")
        var hoehe = 0
        val v = AdView.web(context, args as? String ?: "", { k.invokeMethod("tippen", null) }, { h -> if (h != hoehe) { hoehe = h; k.invokeMethod("hoehe", h) } }) ?: View(context)
        return object : PlatformView {
            override fun getView() = v
            override fun dispose() { (v as? WebView)?.destroy() }
        }
    }
}
