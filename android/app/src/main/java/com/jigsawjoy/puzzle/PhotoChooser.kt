package com.jigsawjoy.puzzle

import android.content.ActivityNotFoundException
import android.content.Context
import android.net.Uri
import android.util.Log
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException

/**
 * Backs the page's `<input type="file" accept="image/(any)" [capture]>` elements.
 *
 * - `capture` present  -> system camera app via ACTION_IMAGE_CAPTURE (TakePicture) writing into
 *   cacheDir/camera/ through our FileProvider. No CAMERA permission is declared, so none is needed.
 *   No camera app -> falls back to the photo picker.
 * - otherwise          -> Android photo picker (PickVisualMedia, images only). No storage
 *   permission; backported through Google Play services on older devices.
 *
 * Contract with WebView: the [ValueCallback] handed to onShowFileChooser MUST be invoked exactly
 * once (null on cancel/failure). If it is dropped, that <input> never fires again. A new request
 * while one is pending cancels the old one first.
 *
 * Must be constructed during Activity.onCreate (activity-result launchers are registered here).
 */
class PhotoChooser(private val activity: ComponentActivity) {

    private var pendingCallback: ValueCallback<Array<Uri>>? = null
    private var pendingCameraFile: File? = null
    private var pendingCameraUri: Uri? = null

    private val pickImage = activity.registerForActivityResult(
        ActivityResultContracts.PickVisualMedia(),
    ) { uri: Uri? ->
        deliver(uri?.let { arrayOf(it) })
    }

    private val takePicture = activity.registerForActivityResult(
        ActivityResultContracts.TakePicture(),
    ) { saved: Boolean ->
        val file = pendingCameraFile
        val uri = pendingCameraUri
        pendingCameraFile = null
        pendingCameraUri = null
        if (saved && file != null && uri != null && file.length() > 0L) {
            deliver(arrayOf(uri))
        } else {
            file?.delete()
            // Camera app ignored EXTRA_OUTPUT, or our process was killed while the camera was
            // open (the page reloaded and its request is gone): tell the player instead of failing silently.
            if (saved || pendingCallback == null) {
                Toast.makeText(activity, R.string.photo_failed, Toast.LENGTH_SHORT).show()
            }
            deliver(null)
        }
    }

    /** Entry point from WebChromeClient.onShowFileChooser. Always returns true (we own the callback). */
    fun show(callback: ValueCallback<Array<Uri>>, params: WebChromeClient.FileChooserParams): Boolean {
        // Never leave an older request dangling.
        pendingCallback?.onReceiveValue(null)
        pendingCallback = callback

        // Captures are copied by the page; old full-resolution files (may carry GPS EXIF) go now.
        cleanCameraCache(activity)
        if (params.isCaptureEnabled && launchCamera()) return true
        if (launchPicker()) return true

        Toast.makeText(activity, R.string.no_photo_app, Toast.LENGTH_SHORT).show()
        deliver(null)
        return true
    }

    /** Cancels a pending request (e.g. the WebView is being torn down). */
    fun cancel() {
        deliver(null)
    }

    private fun deliver(result: Array<Uri>?) {
        val cb = pendingCallback ?: return
        pendingCallback = null
        try {
            cb.onReceiveValue(result)
        } catch (e: RuntimeException) {
            // The WebView may already be destroyed (renderer crash / activity finishing).
            Log.w(TAG, "file chooser callback failed", e)
        }
    }

    private fun launchCamera(): Boolean {
        val file = try {
            val dir = cameraDir(activity).apply { mkdirs() }
            File.createTempFile("capture_", ".jpg", dir)
        } catch (e: IOException) {
            Log.w(TAG, "cannot create camera file", e)
            return false
        }
        val uri = try {
            FileProvider.getUriForFile(activity, "${activity.packageName}.fileprovider", file)
        } catch (e: IllegalArgumentException) {
            file.delete()
            Log.w(TAG, "FileProvider rejected camera file", e)
            return false
        }
        pendingCameraFile = file
        pendingCameraUri = uri
        return try {
            takePicture.launch(uri)
            true
        } catch (_: ActivityNotFoundException) {
            pendingCameraFile = null
            pendingCameraUri = null
            file.delete()
            false
        }
    }

    private fun launchPicker(): Boolean =
        try {
            pickImage.launch(
                PickVisualMediaRequest.Builder()
                    .setMediaType(ActivityResultContracts.PickVisualMedia.ImageOnly)
                    .build(),
            )
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    companion object {
        private const val TAG = "PhotoChooser"

        private fun cameraDir(context: Context) = File(context.cacheDir, "camera")

        /** Deletes leftover captures from earlier sessions. Call once at startup. */
        fun cleanCameraCache(context: Context) {
            cameraDir(context).listFiles()?.forEach { it.delete() }
        }
    }
}
