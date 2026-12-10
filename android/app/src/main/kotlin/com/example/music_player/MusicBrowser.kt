package com.example.music_player

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.view.View
import android.webkit.*
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MusicBrowserFactory(private val messenger: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, id: Int, args: Any?): PlatformView = MusicBrowser(context, messenger, id)
}

/** No JavaScript-to-native interface is exposed to untrusted websites. */
private class MusicBrowser(context: Context, messenger: BinaryMessenger, id: Int) : PlatformView {
    private val channel = MethodChannel(messenger, "melody/browser/$id")
    private val web = WebView(context)
    private var dead = false
    private var error: String? = null
    init {
        web.setBackgroundColor(0xFF202B36.toInt())
        with(web.settings) {
            javaScriptEnabled = true; domStorageEnabled = true
            allowFileAccess = false; allowContentAccess = false
            javaScriptCanOpenWindowsAutomatically = false
            setSupportMultipleWindows(false)
            mediaPlaybackRequiresUserGesture = true
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            setGeolocationEnabled(false)
            if (Build.VERSION.SDK_INT >= 26) safeBrowsingEnabled = true
        }
        CookieManager.getInstance().setAcceptThirdPartyCookies(web, false)
        web.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                if (!request.isForMainFrame) return false
                val uri = request.url
                if (uri.scheme !in setOf("http", "https")) {
                    error = "This link opens another app or a stream. Choose a direct audio file link."; state(); return true
                }
                if (uri.lastPathSegment?.substringAfterLast('.', "")?.lowercase() in MusicDownloads.extensions) {
                    download(uri.toString()); return true
                }
                return false
            }
            override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) { error = null; state() }
            override fun onPageFinished(view: WebView, url: String) { CookieManager.getInstance().flush(); state() }
            override fun onReceivedError(view: WebView, request: WebResourceRequest, failure: WebResourceError) {
                if (request.isForMainFrame) { error = "This page could not load. Check your connection or try another website."; state() }
            }
            override fun onReceivedHttpError(view: WebView, request: WebResourceRequest, response: WebResourceResponse) {
                if (request.isForMainFrame && response.statusCode >= 400) { error = "Website returned HTTP ${response.statusCode}."; state() }
            }
            override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, ssl: SslError) {
                handler.cancel(); error = "This website has an invalid security certificate. Try another website."; state()
            }
            override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
                dead = true
                (web.parent as? android.view.ViewGroup)?.removeView(web)
                web.destroy()
                channel.invokeMethod("state", mapOf("error" to "The browser stopped. Reopen it to continue.", "fatal" to true, "progress" to 100))
                return true
            }
        }
        web.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView, progress: Int) { state() }
            override fun onReceivedTitle(view: WebView, title: String?) { state() }
            override fun onPermissionRequest(request: PermissionRequest) { request.deny() }
        }
        web.setDownloadListener { url, _, _, _, _ -> download(url) }
        web.setOnLongClickListener {
            val hit = web.hitTestResult
            if (hit.type == WebView.HitTestResult.SRC_ANCHOR_TYPE && hit.extra != null) {
                channel.invokeMethod("link", mapOf("url" to hit.extra)); true
            } else false
        }
        channel.setMethodCallHandler { call, result ->
            try {
                check(!dead || call.method == "clear") { "Reopen the browser to continue." }
                when (call.method) {
                    "load" -> {
                        val url = MusicDownloads.webUri(call.argument<String>("url")!!)
                        if (url.lastPathSegment?.substringAfterLast('.', "")?.lowercase() in MusicDownloads.extensions) download(url.toString())
                        else web.loadUrl(url.toString())
                    }
                    "back" -> if (web.canGoBack()) web.goBack()
                    "forward" -> if (web.canGoForward()) web.goForward()
                    "reload" -> web.reload()
                    "stop" -> web.stopLoading()
                    "active" -> if (call.argument<Boolean>("value") == true) web.onResume() else {
                        web.evaluateJavascript("document.querySelectorAll('audio,video').forEach(function(m){m.pause()})", null)
                        web.onPause()
                    }
                    "clear" -> {
                        web.stopLoading(); web.loadUrl("about:blank"); web.clearHistory(); web.clearCache(true)
                        WebStorage.getInstance().deleteAllData()
                        CookieManager.getInstance().removeAllCookies {
                            CookieManager.getInstance().flush()
                            result.success(null)
                        }
                        return@setMethodCallHandler
                    }
                    else -> throw IllegalArgumentException("Unknown browser operation.")
                }
                result.success(null)
            } catch (e: Exception) { result.error("browser", e.message, null) }
        }
    }
    private fun download(url: String) { channel.invokeMethod("download", mapOf("url" to url, "referer" to web.url)) }
    private fun state() {
        if (!dead) channel.invokeMethod("state", mapOf("url" to web.url, "title" to web.title, "progress" to web.progress,
            "back" to web.canGoBack(), "forward" to web.canGoForward(), "error" to error))
    }
    override fun getView(): View = web
    override fun dispose() {
        channel.setMethodCallHandler(null)
        if (!dead) { web.stopLoading(); web.webChromeClient = null; web.destroy() }
        dead = true
    }
}
