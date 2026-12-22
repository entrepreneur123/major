package com.maisonnote.app

import android.annotation.SuppressLint
import android.app.AlertDialog
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.AndroidRuntimeException
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.annotation.RequiresApi
import androidx.core.net.toUri
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.webkit.WebMessageCompat
import androidx.webkit.WebSettingsCompat
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import androidx.webkit.WebViewRenderProcess
import androidx.webkit.WebViewRenderProcessClient
import java.io.ByteArrayInputStream

/**
 * Native shell for the MAISON NOTE web app in assets/www/ (copied from maison-note/web/ at build
 * time). See android/README.md for the JS bridge contract and the security model.
 */
class MainActivity : ComponentActivity() {

    private var webView: WebView? = null
    private lateinit var haptics: Haptics

    private val mainHandler = Handler(Looper.getMainLooper())
    private var splashReleased = false
    private val releaseSplash = Runnable { splashReleased = true }

    private var backQueryInFlight = false
    private var paused = false
    private var lastExternalOpenAt = 0L
    private val backQueryTimeout = Runnable { backQueryInFlight = false }
    private var screen = "" // the page's "#/..." address, kept so that a restart returns to it

    override fun onCreate(savedInstanceState: Bundle?) {
        val splash = installSplashScreen()
        super.onCreate(savedInstanceState)
        splash.setKeepOnScreenCondition { !splashReleased }
        mainHandler.postDelayed(releaseSplash, SPLASH_TIMEOUT_MS)

        // White app with visible system bars: dark status/navigation icons on white.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.light(Color.WHITE, Color.WHITE),
            navigationBarStyle = SystemBarStyle.light(Color.WHITE, Color.WHITE),
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // Let the window extend into the notch area; the WebView is padded away from it below.
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                } else {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
            }
        }

        haptics = Haptics(this)
        screen = savedInstanceState?.getString(STATE_SCREEN).orEmpty()

        val root = FrameLayout(this).apply { setBackgroundColor(Color.WHITE) }
        val web = try {
            WebView(this)
        } catch (e: AndroidRuntimeException) {
            // No/updating WebView provider (MissingWebViewPackageException). Nothing to show.
            Log.e(TAG, "WebView unavailable", e)
            splashReleased = true
            Toast.makeText(this, R.string.webview_missing, Toast.LENGTH_LONG).show()
            finish()
            return
        }
        webView = web
        root.addView(web, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        setContentView(root)

        // Edge-to-edge: keep the page clear of the status bar, navigation bar, notch and keyboard.
        // (With edge-to-edge, adjustResize no longer shrinks the window on API 30+, so the IME
        // inset is applied here; review and search inputs stay above the keyboard.)
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            val ime = insets.getInsets(WindowInsetsCompat.Type.ime())
            v.setPadding(bars.left, bars.top, bars.right, maxOf(bars.bottom, ime.bottom))
            WindowInsetsCompat.CONSUMED
        }

        configureWebView(web)

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() = onBackFromSystem()
        })

        if (webViewTooOld()) askForWebViewUpdate() else web.loadUrl(START_URL + screen)
    }

    /** The page uses features that WebView got in version $MIN_WEBVIEW; an older one would show a blank screen. */
    private fun webViewTooOld(): Boolean {
        val version = WebViewCompat.getCurrentWebViewPackage(this)?.versionName?.substringBefore('.')?.toIntOrNull()
        return version != null && version < MIN_WEBVIEW // unknown: try
    }

    private fun askForWebViewUpdate() {
        splashReleased = true
        val pkg = WebViewCompat.getCurrentWebViewPackage(this)?.packageName ?: "com.google.android.webview"
        AlertDialog.Builder(this)
            .setTitle(R.string.webview_old_title)
            .setMessage(R.string.webview_old)
            .setPositiveButton(R.string.update) { _, _ ->
                openExternal("https://play.google.com/store/apps/details?id=$pkg".toUri())
                finish()
            }
            .setNegativeButton(R.string.close) { _, _ -> finish() }
            .setOnCancelListener { finish() }
            .show()
    }

    /** Android may close the app while the browser is in front: remember the screen for the way back. */
    override fun onSaveInstanceState(outState: Bundle) {
        rememberScreen(webView)
        outState.putString(STATE_SCREEN, screen)
        super.onSaveInstanceState(outState)
    }

    private fun rememberScreen(web: WebView?) {
        val url = web?.url ?: return
        val hash = url.substringAfter('#', "")
        screen = if (url.startsWith(START_URL) && hash.startsWith("/") && hash.length <= MAX_SCREEN_CHARS) "#$hash" else ""
    }

    @SuppressLint("SetJavaScriptEnabled") // JS is the app; content is our own bundled assets only.
    private fun configureWebView(web: WebView) {
        if (BuildConfig.DEBUG) WebView.setWebContentsDebuggingEnabled(true)

        web.setBackgroundColor(Color.WHITE)
        web.overScrollMode = View.OVER_SCROLL_NEVER
        web.isVerticalScrollBarEnabled = false
        web.isHorizontalScrollBarEnabled = false
        // Long-press stays enabled: review and search inputs need text selection and paste.
        // (The page's CSS turns selection off on buttons, cards and bars.)

        web.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true // localStorage: wish list, own reviews, nickname, recent searches
            allowFileAccess = false
            allowContentAccess = false
            @Suppress("DEPRECATION")
            allowFileAccessFromFileURLs = false
            @Suppress("DEPRECATION")
            allowUniversalAccessFromFileURLs = false
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            textZoom = textZoomFor(resources.configuration) // follow the system font size, within limits
            mediaPlaybackRequiresUserGesture = true // the app plays no media
            setSupportZoom(false)
            builtInZoomControls = false
            displayZoomControls = false
            setSupportMultipleWindows(false)
            javaScriptCanOpenWindowsAutomatically = false
            setGeolocationEnabled(false)
            cacheMode = WebSettings.LOAD_DEFAULT
        }
        CookieManager.getInstance().setAcceptCookie(false) // the picture servers of the brands get no way to recognise the phone
        if (WebViewFeature.isFeatureSupported(WebViewFeature.ALGORITHMIC_DARKENING)) {
            WebSettingsCompat.setAlgorithmicDarkeningAllowed(web.settings, false)
        }

        val assetLoader = WebViewAssetLoader.Builder()
            .setDomain(ASSET_DOMAIN)
            .addPathHandler("/assets/www/", WwwOnlyPathHandler(WebViewAssetLoader.AssetsPathHandler(this)))
            .build()

        web.webViewClient = AppWebViewClient(assetLoader)
        web.webChromeClient = AppChromeClient()

        if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_VIEW_RENDERER_CLIENT_BASIC_USAGE)) {
            WebViewCompat.setWebViewRenderProcessClient(web, object : WebViewRenderProcessClient() {
                override fun onRenderProcessUnresponsive(view: WebView, renderer: WebViewRenderProcess?) {
                    // A hung renderer: kill it; onRenderProcessGone then rebuilds the activity.
                    Log.w(TAG, "renderer unresponsive; terminating")
                    renderer?.terminate()
                }

                override fun onRenderProcessResponsive(view: WebView, renderer: WebViewRenderProcess?) = Unit
            })
        }

        // JS -> native. Injected as window.NativeBridge for our origin only (never for anything else
        // that might end up in this WebView). No addJavascriptInterface anywhere.
        if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) {
            WebViewCompat.addWebMessageListener(web, BRIDGE_NAME, setOf(ASSET_ORIGIN)) { _, message, sourceOrigin, isMainFrame, _ ->
                onBridgeMessage(message, sourceOrigin, isMainFrame)
            }
        } else {
            Log.w(TAG, "WEB_MESSAGE_LISTENER unsupported: NativeBridge disabled (splash uses timeout)")
        }
    }

    // ------------------------------------------------------------------ JS -> native

    private fun onBridgeMessage(message: WebMessageCompat, sourceOrigin: Uri, isMainFrame: Boolean) {
        if (!isMainFrame) return
        if (sourceOrigin.toString().trimEnd('/') != ASSET_ORIGIN) return // belt and braces
        if (message.type != WebMessageCompat.TYPE_STRING) return
        val parsed = BridgeMessage.parse(message.data)
        if (parsed == null) {
            if (BuildConfig.DEBUG) Log.d(TAG, "dropped bridge message: ${message.data?.take(200)}")
            return
        }
        when (parsed) {
            is BridgeMessage.Haptic -> haptics.perform(parsed.style)
            BridgeMessage.Ready -> {
                mainHandler.removeCallbacks(releaseSplash)
                splashReleased = true
            }
            is BridgeMessage.OpenUrl -> openExternal(parsed.uri)
            is BridgeMessage.Share -> share(parsed.text)
        }
    }

    private fun openExternal(uri: Uri) {
        // Debounce: a stuck button or a loop in page script must not spam browser launches.
        val now = SystemClock.uptimeMillis()
        if (now - lastExternalOpenAt < EXTERNAL_OPEN_DEBOUNCE_MS) return
        lastExternalOpenAt = now
        val intent = Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE)
        try {
            startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            Toast.makeText(this, R.string.no_browser, Toast.LENGTH_SHORT).show()
        }
    }

    private fun share(text: String) {
        val now = SystemClock.uptimeMillis()
        if (now - lastExternalOpenAt < EXTERNAL_OPEN_DEBOUNCE_MS) return
        lastExternalOpenAt = now
        val intent = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        startActivity(Intent.createChooser(intent, null))
    }

    // ------------------------------------------------------------------ native -> JS

    private fun onBackFromSystem() {
        val web = webView
        if (web == null) {
            finish()
            return
        }
        if (backQueryInFlight) return
        backQueryInFlight = true
        mainHandler.postDelayed(backQueryTimeout, BACK_TIMEOUT_MS) // a page that never answers must not block the button
        web.evaluateJavascript(JS_BACK) { result ->
            mainHandler.removeCallbacks(backQueryTimeout)
            backQueryInFlight = false
            if (result != "true") finish()
        }
    }

    override fun onPause() {
        paused = true
        webView?.let { web ->
            // Let the page react first, then freeze every JS timer / layout pass so the app costs
            // no CPU in the background. pauseTimers() is process-wide, so it waits for the callback.
            web.evaluateJavascript(JS_PAUSE) { if (paused && webView != null) web.pauseTimers() }
            web.onPause()
        }
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        paused = false
        webView?.let {
            it.resumeTimers()
            it.onResume()
            it.evaluateJavascript(JS_RESUME, null)
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        // The WebView survives config changes (configChanges); only the text size needs updating.
        webView?.settings?.textZoom = textZoomFor(newConfig)
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        destroyWebView()
        super.onDestroy()
    }

    private fun destroyWebView() {
        val web = webView ?: return
        webView = null
        (web.parent as? ViewGroup)?.removeView(web)
        web.stopLoading()
        web.webChromeClient = null
        web.destroy()
    }

    // ------------------------------------------------------------------ WebView clients

    private inner class AppWebViewClient(private val assetLoader: WebViewAssetLoader) : WebViewClient() {

        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            val url = request.url
            val scheme = url.scheme?.lowercase()
            if (scheme != "http" && scheme != "https") return null // data:, blob: etc. are local
            // Our bundled files (404 if missing). The only thing that may come from the network is a picture: the
            // preview picture of a brand's own page (web/js/official.js). Pages, scripts and data get a hard 403.
            assetLoader.shouldInterceptRequest(url)?.let { return it }
            if (isOwnOrigin(url)) return errorResponse(404)
            return if (isRemotePicture(request)) null else errorResponse(403)
        }

        private fun isRemotePicture(request: WebResourceRequest) =
            !request.isForMainFrame && request.method == "GET" && request.url.scheme.equals("https", ignoreCase = true) &&
                request.requestHeaders.entries.any { (k, v) -> k.equals("Accept", ignoreCase = true) && v.startsWith("image/") }

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            val url = request.url
            if (isOwnOrigin(url)) return false // in-app navigation within the bundled pages
            BridgeMessage.parseExternalUrl(url.toString())?.let { external ->
                if (request.isForMainFrame) openExternal(external)
            }
            return true // everything else (http:, intent:, file:, javascript:, ...) is blocked
        }

        @RequiresApi(Build.VERSION_CODES.O) // only ever invoked on API 26+
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            // The renderer crashed or was killed for memory. The WebView is now unusable; rebuild
            // the activity instead of letting the app crash. Guard against a crash loop.
            Log.e(TAG, "render process gone (crash=${detail.didCrash()})")
            rememberScreen(view)
            if (view == webView) destroyWebView()
            val now = SystemClock.elapsedRealtime()
            if (now - lastRendererLossAt < RENDERER_LOOP_WINDOW_MS) rendererLossCount++ else rendererLossCount = 1
            lastRendererLossAt = now
            if (rendererLossCount > 1) screen = "" // that screen may be what kills it: start from home
            if (rendererLossCount > MAX_RENDERER_RECREATES) finish() else recreate()
            return true
        }
    }

    private inner class AppChromeClient : WebChromeClient() {
        // No onShowFileChooser override: the app has no file inputs, so the default (no chooser) applies.
        override fun onPermissionRequest(request: PermissionRequest) = request.deny() // no mic/cam/MIDI

        override fun onGeolocationPermissionsShowPrompt(origin: String, callback: GeolocationPermissions.Callback) =
            callback.invoke(origin, false, false)
    }

    /** Serves only assets/www/: other APK assets are not reachable from the page. */
    private class WwwOnlyPathHandler(private val delegate: WebViewAssetLoader.PathHandler) : WebViewAssetLoader.PathHandler {
        override fun handle(path: String): WebResourceResponse? {
            if (path.isEmpty() || path.contains("..") || path.contains('\\')) return null
            return delegate.handle("www/$path")
        }
    }

    companion object {
        const val ASSET_DOMAIN = "appassets.androidplatform.net"
        const val ASSET_ORIGIN = "https://$ASSET_DOMAIN"
        const val START_URL = "$ASSET_ORIGIN/assets/www/index.html"
        private const val BRIDGE_NAME = "NativeBridge"
        private const val TAG = "MaisonNote"

        private const val SPLASH_TIMEOUT_MS = 2500L
        private const val EXTERNAL_OPEN_DEBOUNCE_MS = 1000L
        private const val BACK_TIMEOUT_MS = 2000L
        private const val STATE_SCREEN = "screen"
        private const val MAX_SCREEN_CHARS = 500
        private const val MIN_WEBVIEW = 88

        private const val JS_BACK = "(window.__onAndroidBack ? window.__onAndroidBack() : false)"
        private const val JS_PAUSE = "window.__onAndroidPause && window.__onAndroidPause()"
        private const val JS_RESUME = "window.__onAndroidResume && window.__onAndroidResume()"

        // Text size follows Settings > Font size, clamped so the fixed-height bars and cards keep working.
        private const val MIN_TEXT_ZOOM = 85
        private const val MAX_TEXT_ZOOM = 130
        private fun textZoomFor(config: Configuration) =
            (config.fontScale * 100).toInt().coerceIn(MIN_TEXT_ZOOM, MAX_TEXT_ZOOM)

        private const val RENDERER_LOOP_WINDOW_MS = 60_000L
        private const val MAX_RENDERER_RECREATES = 3
        private var lastRendererLossAt = 0L
        private var rendererLossCount = 0

        private fun isOwnOrigin(url: Uri) =
            "https".equals(url.scheme, ignoreCase = true) && ASSET_DOMAIN.equals(url.host, ignoreCase = true)

        private fun errorResponse(status: Int) = WebResourceResponse(
            "text/plain", "utf-8", status, if (status == 404) "Not Found" else "Forbidden",
            emptyMap(), ByteArrayInputStream(ByteArray(0)),
        )
    }
}
