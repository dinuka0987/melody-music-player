package com.example.music_player

import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.webkit.CookieManager
import android.webkit.URLUtil
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** System-owned transfers survive Flutter/activity/process termination. */
class MusicDownloads(private val context: Context) {
    private val manager = context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private val prefs = context.getSharedPreferences("music_downloads", Context.MODE_PRIVATE)
    private val prepared = ConcurrentHashMap<String, Prepared>()
    private data class Prepared(val url: String, val mime: String, val name: String, val agent: String, val referer: String?, val created: Long)
    companion object {
        val worker = Executors.newSingleThreadExecutor()
        val extensions = setOf("mp3", "m4a", "aac", "wav", "flac", "ogg", "opus", "wma")
        fun webUri(value: String): Uri {
            val uri = Uri.parse(value)
            require(uri.scheme in setOf("http", "https") && !uri.host.isNullOrBlank() && uri.userInfo == null) { "Use an HTTP or HTTPS address." }
            return uri
        }
    }

    fun attach(messenger: BinaryMessenger) {
        val main = Handler(Looper.getMainLooper())
        MethodChannel(messenger, "melody/downloads").setMethodCallHandler { call, result ->
            if (call.method == "clearBrowsing") {
                val view = android.webkit.WebView(context)
                view.clearCache(true); view.destroy()
                android.webkit.WebStorage.getInstance().deleteAllData()
                CookieManager.getInstance().removeAllCookies {
                    CookieManager.getInstance().flush(); result.success(null)
                }
                return@setMethodCallHandler
            }
            // Read browser cookies on the WebView thread; never expose them to Dart or webpages.
            val url = call.argument<String>("url")
            val cookie = try { if (url != null) CookieManager.getInstance().getCookie(url) else null } catch (_: Exception) { null }
            worker.execute {
                try {
                    val value: Any? = when (call.method) {
                        "prepare" -> prepare(url ?: "", cookie, call.argument<String>("referer"))
                        "enqueue" -> enqueue(call.argument<String>("token")!!, call.argument<String>("name")!!, call.argument<Boolean>("wifiOnly") == true)
                        "list" -> list()
                        "cancel" -> { val id = call.argument<Number>("id")!!.toLong(); owned(id); manager.remove(id); forget(id); null }
                        "forget" -> { forget(call.argument<Number>("id")!!.toLong()); null }
                        "song" -> song(call.argument<Number>("id")!!.toLong())
                        else -> throw IllegalArgumentException("Unknown download operation.")
                    }
                    main.post { result.success(value) }
                } catch (e: Exception) { main.post { result.error("download", e.message ?: "Download could not finish.", null) } }
            }
        }
    }

    private fun prepare(input: String, initialCookie: String?, source: String?): Map<String, Any?> {
        var url = webUri(input).toString()
        var cookie = initialCookie
        val agent = android.webkit.WebSettings.getDefaultUserAgent(context)
        val referer = try { source?.takeIf { it.isNotBlank() }?.let { webUri(it).toString() } } catch (_: Exception) { null }
        var mime = ""; var disposition: String? = null; var size = -1L
        var resolved = false
        for (hop in 0..8) {
            val connection = URL(url).openConnection() as HttpURLConnection
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 15000; connection.readTimeout = 15000
            connection.requestMethod = "GET"
            connection.setRequestProperty("Range", "bytes=0-1023")
            connection.setRequestProperty("User-Agent", agent)
            if (referer != null && !(referer.startsWith("https:") && url.startsWith("http:"))) connection.setRequestProperty("Referer", referer)
            if (!cookie.isNullOrBlank()) connection.setRequestProperty("Cookie", cookie)
            try {
                val status = connection.responseCode
                if (status in setOf(301, 302, 303, 307, 308)) {
                    val location = connection.getHeaderField("Location") ?: throw IllegalArgumentException("This link has an invalid redirect.")
                    val next = webUri(URL(URL(url), location).toString()).toString()
                    require(!(url.startsWith("https:") && next.startsWith("http:"))) { "This link redirects to an insecure download." }
                    url = next
                    cookie = CookieManager.getInstance().getCookie(url)
                    continue
                }
                require(status in 200..299) { "The website returned HTTP $status. Open the page and obtain a fresh audio link." }
                mime = connection.contentType?.substringBefore(';')?.trim()?.lowercase() ?: "application/octet-stream"
                disposition = connection.getHeaderField("Content-Disposition")
                size = connection.getHeaderField("Content-Range")?.substringAfterLast('/')?.toLongOrNull() ?: connection.contentLengthLong
                resolved = true
                break
            } finally { connection.disconnect() }
        }
        require(resolved) { "This download redirects too many times." }
        var name = URLUtil.guessFileName(url, disposition, mime)
        var extension = name.substringAfterLast('.', "").lowercase()
        val generic = mime in setOf("application/octet-stream", "binary/octet-stream", "application/ogg", "application/x-ogg")
        require(mime.startsWith("audio/") || (generic && extension in extensions)) { "This link is a webpage or another file type. Choose a direct audio download link." }
        if (extension !in extensions) {
            extension = when (mime) {
                "audio/mpeg", "audio/mp3" -> "mp3"
                "audio/mp4", "audio/x-m4a" -> "m4a"
                "audio/wav", "audio/x-wav", "audio/wave" -> "wav"
                "audio/flac", "audio/x-flac" -> "flac"
                "audio/ogg", "application/ogg" -> "ogg"
                "audio/opus" -> "opus"
                "audio/aac", "audio/aacp" -> "aac"
                "audio/x-ms-wma" -> "wma"
                else -> throw IllegalArgumentException("This audio format is not supported by Melody.")
            }
            name = name.substringBeforeLast('.', name) + ".$extension"
        }
        name = safeName(name)
        prepared.entries.removeIf { System.currentTimeMillis() - it.value.created > 600000 }
        val token = UUID.randomUUID().toString()
        prepared[token] = Prepared(url, mime, name, agent, referer, System.currentTimeMillis())
        return mapOf("token" to token, "url" to url, "name" to name, "mime" to mime, "size" to size, "host" to Uri.parse(url).host)
    }

    private fun safeName(value: String): String {
        val clean = value.replace(Regex("[\\\\/\\p{Cntrl}<>:\"|?*]"), "_").trim().trimStart('.')
        val ext = clean.substringAfterLast('.', "").lowercase()
        require(ext in extensions) { "Keep a supported audio extension such as .mp3 or .m4a." }
        return clean.substringBeforeLast('.').take(100).ifBlank { "Audio" } + ".$ext"
    }

    private fun enqueue(token: String, requestedName: String, wifiOnly: Boolean): Long {
        val info = prepared[token] ?: throw IllegalArgumentException("This link expired. Check it again.")
        require(System.currentTimeMillis() - info.created < 600000) { "Check this link again before downloading." }
        var name = safeName(requestedName)
        val records = records()
        val publicDir = if (Build.VERSION.SDK_INT >= 29) File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "Melody")
            else File(context.getExternalFilesDir(Environment.DIRECTORY_MUSIC), "Melody")
        val base = name.substringBeforeLast('.'); val extension = name.substringAfterLast('.')
        var number = 1
        while (File(publicDir, name).exists() || records.any { it.optString("name") == name }) { name = "$base (${number++}).$extension" }
        val request = DownloadManager.Request(webUri(info.url))
            .setTitle(name).setDescription("Melody music download").setMimeType(info.mime)
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setAllowedOverMetered(true).setAllowedOverRoaming(false)
        if (wifiOnly) request.setAllowedNetworkTypes(DownloadManager.Request.NETWORK_WIFI)
        if (Build.VERSION.SDK_INT >= 29) request.setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "Melody/$name")
        else request.setDestinationInExternalFilesDir(context, Environment.DIRECTORY_MUSIC, "Melody/$name")
        request.addRequestHeader("User-Agent", info.agent)
        info.referer?.takeIf { !(it.startsWith("https:") && info.url.startsWith("http:")) }?.let { request.addRequestHeader("Referer", it) }
        CookieManager.getInstance().getCookie(info.url)?.takeIf { it.isNotBlank() }?.let { request.addRequestHeader("Cookie", it) }
        val id = manager.enqueue(request)
        records.add(JSONObject().put("id", id).put("url", info.url).put("name", name).put("created", System.currentTimeMillis()))
        save(records)
        prepared.remove(token)
        return id
    }

    private fun records(): MutableList<JSONObject> {
        val array = JSONArray(prefs.getString("records", "[]"))
        return (0 until array.length()).map { array.getJSONObject(it) }.toMutableList()
    }
    private fun save(rows: List<JSONObject>) { prefs.edit().putString("records", JSONArray(rows).toString()).commit() }
    private fun owned(id: Long): JSONObject = records().firstOrNull { it.getLong("id") == id } ?: throw IllegalArgumentException("This download is no longer in Melody.")
    private fun forget(id: Long) { owned(id); save(records().filter { it.getLong("id") != id }) }

    fun list(): List<Map<String, Any?>> = records().asReversed().map { record ->
        val id = record.getLong("id")
        var state = "missing"; var received = 0L; var total = -1L; var message = "This download was removed by Android."
        manager.query(DownloadManager.Query().setFilterById(id))?.use { cursor ->
            if (cursor.moveToFirst()) {
                fun number(column: String) = cursor.getLong(cursor.getColumnIndexOrThrow(column))
                received = number(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR); total = number(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                val status = number(DownloadManager.COLUMN_STATUS).toInt()
                state = when (status) {
                    DownloadManager.STATUS_SUCCESSFUL -> "complete"
                    DownloadManager.STATUS_RUNNING -> "running"
                    DownloadManager.STATUS_PENDING -> "queued"
                    DownloadManager.STATUS_PAUSED -> "waiting"
                    else -> "failed"
                }
                val reason = number(DownloadManager.COLUMN_REASON).toInt()
                message = when {
                    state == "waiting" -> if (reason == DownloadManager.PAUSED_QUEUED_FOR_WIFI) "Waiting for Wi-Fi" else "Waiting for a connection; Android will retry"
                    state == "failed" -> when (reason) {
                        DownloadManager.ERROR_INSUFFICIENT_SPACE -> "Not enough storage space"
                        DownloadManager.ERROR_FILE_ALREADY_EXISTS -> "A file with this name already exists"
                        in 400..599 -> "Website returned HTTP $reason; open the page for a fresh link"
                        else -> "Download failed; check your connection and retry"
                    }
                    else -> state.replaceFirstChar { it.uppercase() }
                }
                if (state == "complete") {
                    try { complete(id, record) } catch (e: Exception) { state = "invalid"; message = e.message ?: "The downloaded file is not playable audio." }
                }
            }
        }
        mapOf("id" to id, "name" to record.getString("name"), "url" to record.getString("url"), "state" to state,
            "received" to received, "total" to total, "message" to message)
    }

    fun complete(id: Long, knownRecord: JSONObject? = null) {
        val record = knownRecord ?: owned(id)
        if (prefs.getBoolean("indexed-$id", false)) return
        val uri = manager.getUriForDownloadedFile(id) ?: throw IllegalStateException("This audio file is no longer available.")
        val reader = MediaMetadataRetriever()
        try {
            reader.setDataSource(context, uri)
            require((reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0) > 0) { "The downloaded file is not valid audio or is unsupported on this device." }
        } finally { reader.release() }
        manager.query(DownloadManager.Query().setFilterById(id))?.use { cursor ->
            if (cursor.moveToFirst()) {
                val local = Uri.parse(cursor.getString(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI)))
                if (local.scheme == "file") {
                    if (Build.VERSION.SDK_INT < 29) {
                        val imported = File(context.filesDir, "imports/download-$id-${record.getString("name")}")
                        imported.parentFile!!.mkdirs()
                        if (!imported.exists()) {
                            val stage = File(imported.parentFile, "${imported.name}.part")
                            try { File(local.path!!).copyTo(stage, overwrite = true); check(stage.renameTo(imported)) } finally { stage.delete() }
                        }
                    } else {
                        val done = CountDownLatch(1)
                        MediaScannerConnection.scanFile(context, arrayOf(local.path), null) { _, _ -> done.countDown() }
                        done.await(5, TimeUnit.SECONDS)
                    }
                }
            }
        }
        prefs.edit().putBoolean("indexed-$id", true).commit()
    }

    private fun song(id: Long): Map<String, Any?> {
        val record = owned(id)
        complete(id)
        val uri = manager.getUriForDownloadedFile(id) ?: throw IllegalStateException("This audio file is no longer available.")
        val reader = MediaMetadataRetriever()
        val row = mutableMapOf<String, Any?>("id" to uri.toString(), "filePath" to uri.toString(), "fileName" to record.getString("name"),
            "fileFormat" to record.getString("name").substringAfterLast('.').uppercase(), "folder" to "Melody downloads", "dateAdded" to record.getLong("created"))
        try {
            reader.setDataSource(context, uri)
            row["title"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)?.takeIf { it.isNotBlank() } ?: record.getString("name").substringBeforeLast('.')
            row["artist"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST) ?: "Unknown artist"
            row["album"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM) ?: "Unknown album"
            row["genre"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE) ?: "Uncategorized"
            row["duration"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0
            val art = File(context.filesDir, "artwork/download-$id.jpg")
            reader.embeddedPicture?.let { if (!art.exists()) { art.parentFile!!.mkdirs(); art.writeBytes(it) } }
            if (art.exists()) row["artworkPath"] = art.path
        } finally { reader.release() }
        return row
    }
}

class MusicDownloadReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != DownloadManager.ACTION_DOWNLOAD_COMPLETE) return
        val id = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1)
        val pending = goAsync()
        MusicDownloads.worker.execute {
            try { MusicDownloads(context.applicationContext).complete(id) } catch (_: Exception) { /* Queried status supplies the user-visible failure. */ }
            finally { pending.finish() }
        }
    }
}
