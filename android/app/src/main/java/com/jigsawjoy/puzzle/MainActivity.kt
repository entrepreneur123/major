package com.jigsawjoy.puzzle

import android.annotation.SuppressLint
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
import android.webkit.GeolocationPermissions
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.ValueCallback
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
import androidx.activity.enableEdgeToEdge
import androidx.annotation.RequiresApi
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.webkit.WebMessageCompat
import androidx.webkit.WebSettingsCompat
import androidx.webkit.WebViewAssetLoader
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import androidx.webkit.WebViewRenderProcess
import androidx.webkit.WebViewRenderProcessClient
import java.io.ByteArrayInputStream

/**
 * Native shell for the HTML5 game in assets/www/ (copied from the repo's web/ at build time).
 * See android/README.md for the JS bridge contract and the security model.
 */
class MainActivity : ComponentActivity() {

    private var webView: WebView? = null
    private lateinit var haptics: Haptics
    private lateinit var photoChooser: PhotoChooser

    private val mainHandler = Handler(Looper.getMainLooper())
    private var splashReleased = false
    private val releaseSplash = Runnable { splashReleased = true }

    private var backQueryInFlight = false
    private var paused = false
    private var lastExternalOpenAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        val splash = installSplashScreen()
        super.onCreate(savedInstanceState)
        splash.setKeepOnScreenCondition { !splashReleased }
        mainHandler.postDelayed(releaseSplash, SPLASH_TIMEOUT_MS)

        enableEdgeToEdge()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // Let the window extend into the notch area; we pad the WebView away from it below.
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                } else {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
            }
        }

        haptics = Haptics(this)
        photoChooser = PhotoChooser(this) // registers activity-result launchers: must be in onCreate
        // After process death a camera capture may still be on its way back: keep the folder then.
        if (savedInstanceState == null) PhotoChooser.cleanCameraCache(this)

        val root = FrameLayout(this).apply { setBackgroundColor(SKY_BLUE) }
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

        // Edge-to-edge + immersive: pad only for display cutouts (and the IME, if one ever shows),
        // never for the hidden system bars, so the game uses the whole screen but no notch.
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
            val cutout = insets.getInsets(WindowInsetsCompat.Type.displayCutout())
            val ime = insets.getInsets(WindowInsetsCompat.Type.ime())
            v.setPadding(cutout.left, cutout.top, cutout.right, maxOf(cutout.bottom, ime.bottom))
            WindowInsetsCompat.CONSUMED
        }
        hideSystemBars()

        configureWebView(web)

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() = onBackFromSystem()
        })

        web.loadUrl(START_URL)
    }

    @SuppressLint("SetJavaScriptEnabled") // JS is the game; content is our own bundled assets only.
    private fun configureWebView(web: WebView) {
        if (BuildConfig.DEBUG) WebView.setWebContentsDebuggingEnabled(true)

        web.setBackgroundColor(SKY_BLUE)
        web.overScrollMode = View.OVER_SCROLL_NEVER
        web.isVerticalScrollBarEnabled = false
        web.isHorizontalScrollBarEnabled = false
        // No long-press context menu / text selection / system haptic: the game owns all touch.
        web.setOnLongClickListener { true }
        web.isLongClickable = false
        web.isHapticFeedbackEnabled = false

        web.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true // localStorage + IndexedDB (save data)
            allowFileAccess = false
            allowContentAccess = false
            @Suppress("DEPRECATION")
            allowFileAccessFromFileURLs = false
            @Suppress("DEPRECATION")
            allowUniversalAccessFromFileURLs = false
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            textZoom = 100 // fixed-layout game UI: ignore the system font scale
            mediaPlaybackRequiresUserGesture = false // WebAudio SFX
            setSupportZoom(false)
            builtInZoomControls = false
            displayZoomControls = false
            setSupportMultipleWindows(false)
            javaScriptCanOpenWindowsAutomatically = false
            setGeolocationEnabled(false)
            cacheMode = WebSettings.LOAD_DEFAULT
        }
        if (WebViewFeature.isFeatureSupported(WebViewFeature.ALGORITHMIC_DARKENING)) {
            WebSettingsCompat.setAlgorithmicDarkeningAllowed(web.settings, false)
        }

        val assetLoader = WebViewAssetLoader.Builder()
            .setDomain(ASSET_DOMAIN)
            .addPathHandler("/assets/www/", WwwOnlyPathHandler(WebViewAssetLoader.AssetsPathHandler(this)))
            .build()

        web.webViewClient = GameWebViewClient(assetLoader)
        web.webChromeClient = GameChromeClient()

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
            BridgeMessage.Exit -> finish()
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

    // ------------------------------------------------------------------ native -> JS

    private fun onBackFromSystem() {
        val web = webView
        if (web == null) {
            finish()
            return
        }
        if (backQueryInFlight) return
        backQueryInFlight = true
        web.evaluateJavascript(JS_BACK) { result ->
            backQueryInFlight = false
            if (result != "true") finish()
        }
    }

    override fun onPause() {
        paused = true
        webView?.let { web ->
            // Save first, then freeze every JS timer / layout pass so a backgrounded game
            // costs no CPU. pauseTimers() is process-wide, so it waits for the save callback.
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

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemBars()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        hideSystemBars() // WebView survives (configChanges); just re-assert immersive mode.
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        if (::photoChooser.isInitialized) photoChooser.cancel()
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

    private fun hideSystemBars() {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        controller.hide(WindowInsetsCompat.Type.systemBars())
    }

    // ------------------------------------------------------------------ WebView clients

    private inner class GameWebViewClient(private val assetLoader: WebViewAssetLoader) : WebViewClient() {

        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            val url = request.url
            val scheme = url.scheme?.lowercase()
            if (scheme != "http" && scheme != "https") return null // data:, blob: etc. are local
            // Our bundled files (404 if missing), anything else a hard 403: the game never touches
            // the network, even if a future change were to add the INTERNET permission.
            return assetLoader.shouldInterceptRequest(url) ?: errorResponse(if (isOwnOrigin(url)) 404 else 403)
        }

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            val url = request.url
            if (isOwnOrigin(url)) return false // in-app navigation within the bundled game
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
            if (view == webView) destroyWebView()
            val now = SystemClock.elapsedRealtime()
            if (now - lastRendererLossAt < RENDERER_LOOP_WINDOW_MS) rendererLossCount++ else rendererLossCount = 1
            lastRendererLossAt = now
            if (rendererLossCount > MAX_RENDERER_RECREATES) finish() else recreate()
            return true
        }
    }

    private inner class GameChromeClient : WebChromeClient() {
        override fun onShowFileChooser(
            webView: WebView,
            filePathCallback: ValueCallback<Array<Uri>>,
            fileChooserParams: FileChooserParams,
        ): Boolean = photoChooser.show(filePathCallback, fileChooserParams)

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
        private const val TAG = "JigsawJoy"

        private const val SPLASH_TIMEOUT_MS = 2500L
        private const val EXTERNAL_OPEN_DEBOUNCE_MS = 1000L

        private const val JS_BACK = "(window.__onAndroidBack ? window.__onAndroidBack() : false)"
        private const val JS_PAUSE = "window.__onAndroidPause && window.__onAndroidPause()"
        private const val JS_RESUME = "window.__onAndroidResume && window.__onAndroidResume()"

        private val SKY_BLUE = Color.rgb(0x4F, 0xB6, 0xF0)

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
