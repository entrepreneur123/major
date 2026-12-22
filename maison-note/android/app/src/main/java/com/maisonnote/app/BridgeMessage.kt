package com.maisonnote.app

import android.net.Uri
import androidx.core.net.toUri
import org.json.JSONException
import org.json.JSONObject

/**
 * The JS -> native message contract (`NativeBridge.postMessage(JSON.stringify(msg))`).
 *
 * Every message is untrusted input: size-capped, parsed as JSON, and only the known `type`s with
 * valid fields survive. Anything else parses to null and is dropped.
 */
sealed interface BridgeMessage {
    data class Haptic(val style: Haptics.Style) : BridgeMessage
    data object Ready : BridgeMessage
    data class OpenUrl(val uri: Uri) : BridgeMessage
    data class Share(val text: String) : BridgeMessage

    companion object {
        const val MAX_MESSAGE_CHARS = 4096
        const val MAX_URL_CHARS = 2048
        const val MAX_SHARE_CHARS = 1000

        fun parse(raw: String?): BridgeMessage? {
            if (raw == null || raw.isEmpty() || raw.length > MAX_MESSAGE_CHARS) return null
            val json = try {
                JSONObject(raw)
            } catch (_: JSONException) {
                return null
            }
            return when (json.optString("type")) {
                "haptic" -> Haptics.Style.fromWire(json.optString("style"))?.let { Haptic(it) }
                "ready" -> Ready
                "openUrl" -> parseExternalUrl(json.optString("url"))?.let { OpenUrl(it) }
                "share" -> json.optString("text").trim().takeIf { it.isNotEmpty() && it.length <= MAX_SHARE_CHARS }?.let { Share(it) }
                else -> null
            }
        }

        /** Only absolute https URLs to some other host, no credentials. */
        fun parseExternalUrl(url: String?): Uri? {
            if (url == null || url.isEmpty() || url.length > MAX_URL_CHARS) return null
            val uri = url.toUri()
            if (!"https".equals(uri.scheme, ignoreCase = true)) return null
            val host = uri.host
            if (host.isNullOrEmpty() || uri.userInfo != null) return null
            if (host.equals(MainActivity.ASSET_DOMAIN, ignoreCase = true)) return null
            return uri
        }
    }
}
