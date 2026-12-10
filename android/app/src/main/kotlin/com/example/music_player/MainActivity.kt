package com.example.music_player

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.media.MediaMetadataRetriever
import android.media.audiofx.Equalizer
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import androidx.core.content.FileProvider

class MainActivity : AudioServiceActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var permissionResult: MethodChannel.Result? = null
    private var folderResult: MethodChannel.Result? = null
    private var folderDestination: String? = null
    private var equalizer: Equalizer? = null
    private var bass: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var effectSession = -1
    private val formats = setOf("mp3", "wav", "aac", "m4a", "flac", "ogg", "opus", "wma")
    private val mediaPermission get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO else Manifest.permission.READ_EXTERNAL_STORAGE

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MusicDownloads(applicationContext).attach(flutterEngine.dartExecutor.binaryMessenger)
        flutterEngine.platformViewsController.registry.registerViewFactory("melody/browser", MusicBrowserFactory(flutterEngine.dartExecutor.binaryMessenger))
        val resolver = applicationContext.contentResolver
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "melody/library_changes").setStreamHandler(object : EventChannel.StreamHandler {
            private var observer: ContentObserver? = null
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                observer?.let { resolver.unregisterContentObserver(it) }
                observer = object : ContentObserver(Handler(Looper.getMainLooper())) {
                    override fun onChange(selfChange: Boolean) { events.success(null) }
                }
                resolver.registerContentObserver(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, true, observer!!)
            }
            override fun onCancel(arguments: Any?) {
                observer?.let { resolver.unregisterContentObserver(it) }
                observer = null
            }
        })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "melody/device").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "permission" -> result.success(permissionState())
                    "requestPermission" -> {
                        if (permissionState() == "granted") result.success("granted")
                        else if (permissionResult != null) result.error("busy", "Permission request already open", null)
                        else {
                            permissionResult = result
                            getPreferences(0).edit().putBoolean("requested", true).apply()
                            requestPermissions(arrayOf(mediaPermission), 410)
                        }
                    }
                    "openSettings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(null)
                    }
                    "contactDeveloper" -> {
                        val feedback = call.argument<Boolean>("feedback") == true
                        val subject = if (feedback) "Melody feedback" else "Contact about Melody"
                        val body = if (feedback) "Hi Dinuka,\n\nI'd like to share feedback about Melody:\n\n" else "Hi Dinuka,\n\n"
                        val uri = Uri.parse("mailto:dinukadilshan1009@gmail.com?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}")
                        try {
                            startActivity(Intent(Intent.ACTION_SENDTO, uri))
                            result.success(true)
                        } catch (_: android.content.ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    "scan" -> background(result) { scanMusic() }
                    "share" -> {
                        val source = Uri.parse(call.argument<String>("uri") ?: "")
                        val title = (call.argument<String>("title") ?: "Song").take(200)
                        val format = call.argument<String>("format")?.lowercase() ?: ""
                        worker.execute {
                            try {
                                val uri = when (source.scheme) {
                                    "content" -> {
                                        contentResolver.openFileDescriptor(source, "r")?.use { }
                                            ?: throw java.io.FileNotFoundException("This audio file is no longer available.")
                                        source
                                    }
                                    "file" -> {
                                        val file = File(source.path ?: "").canonicalFile
                                        val imports = File(filesDir, "imports").canonicalFile
                                        require(file.path.startsWith(imports.path + File.separator) && file.isFile) { "This imported audio file is no longer available." }
                                        val displayName = file.name.replaceFirst(Regex("^[a-f0-9]{64}-"), "")
                                        FileProvider.getUriForFile(this, "$packageName.music.share", file, displayName)
                                    }
                                    else -> throw IllegalArgumentException("Only downloaded or local audio files can be shared.")
                                }
                                val detected = contentResolver.getType(uri)
                                val mime = detected?.takeIf { it.startsWith("audio/") } ?: when (format) {
                                    "mp3" -> "audio/mpeg"
                                    "m4a" -> "audio/mp4"
                                    "aac" -> "audio/aac"
                                    "wav" -> "audio/wav"
                                    "flac" -> "audio/flac"
                                    "ogg" -> "audio/ogg"
                                    "opus" -> "audio/opus"
                                    "wma" -> "audio/x-ms-wma"
                                    else -> "audio/*"
                                }
                                val send = Intent(Intent.ACTION_SEND).apply {
                                    type = mime
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    putExtra(Intent.EXTRA_SUBJECT, title)
                                    putExtra(Intent.EXTRA_TITLE, title)
                                    clipData = ClipData.newUri(contentResolver, title, uri)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                runOnUiThread {
                                    try {
                                        check(!isFinishing && !isDestroyed) { "Open Melody again to share this song." }
                                        startActivity(Intent.createChooser(send, "Share song"))
                                        result.success(null)
                                    } catch (e: Exception) { result.error("share", e.message, null) }
                                }
                            } catch (e: Exception) { runOnUiThread { result.error("share", e.message ?: "This song could not be shared.", null) } }
                        }
                    }
                    "duplicates" -> background(result) {
                        val groups = mutableMapOf<String, MutableList<String>>()
                        var skipped = 0
                        for (address in call.argument<List<String>>("uris") ?: emptyList()) {
                            try {
                                val digest = MessageDigest.getInstance("SHA-256")
                                contentResolver.openInputStream(Uri.parse(address))!!.use { input ->
                                    val buffer = ByteArray(65536)
                                    while (true) {
                                        val size = input.read(buffer)
                                        if (size < 0) break
                                        digest.update(buffer, 0, size)
                                    }
                                }
                                val hash = digest.digest().joinToString("") { "%02x".format(it) }
                                groups.getOrPut(hash) { mutableListOf() }.add(address)
                            } catch (_: Exception) { skipped++ }
                        }
                        mapOf("groups" to groups.values.filter { it.size > 1 }, "skipped" to skipped)
                    }
                    "readablePath" -> background(result) {
                        val uri = Uri.parse(call.argument<String>("uri")!!)
                        if (uri.scheme == "file") uri.path else {
                            // Only used for embedded lyrics; retain one temporary copy at a time.
                            val target = File(cacheDir, "lyrics-audio")
                            contentResolver.openInputStream(uri)?.use { input -> target.outputStream().use { input.copyTo(it) } }
                            target.path
                        }
                    }
                    "importFolder" -> {
                        if (folderResult != null) result.error("busy", "Folder picker already open", null)
                        else {
                            folderResult = result
                            folderDestination = call.argument<String>("destination")
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION), 411)
                        }
                    }
                    "openLocation" -> {
                        val uri = Uri.parse(call.argument<String>("uri")!!)
                        if (uri.scheme != "content") result.error("unavailable", "Private imported files are stored inside Melody. Original files are unchanged.", null)
                        else {
                            val intent = Intent(Intent.ACTION_VIEW).setDataAndType(uri, "audio/*").addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            startActivity(Intent.createChooser(intent, "Open audio with"))
                            result.success(null)
                        }
                    }
                    "effects" -> {
                        val session = call.argument<Int>("session")!!
                        if (effectSession != session) {
                            releaseEffects()
                            effectSession = session
                            equalizer = try { Equalizer(0, session) } catch (_: Exception) { null }
                            bass = try { BassBoost(0, session) } catch (_: Exception) { null }
                            virtualizer = try { Virtualizer(0, session) } catch (_: Exception) { null }
                        }
                        val eq = equalizer
                        result.success(mapOf(
                            "equalizer" to (eq != null), "bass" to (bass?.strengthSupported == true),
                            "virtualizer" to (virtualizer?.strengthSupported == true),
                            "bassStrength" to (if (bass?.enabled == true) bass?.roundedStrength?.toInt() else 0),
                            "virtualizerStrength" to (if (virtualizer?.enabled == true) virtualizer?.roundedStrength?.toInt() else 0),
                            "enabled" to (eq?.enabled ?: false),
                            "min" to (eq?.bandLevelRange?.get(0)?.toInt() ?: -1500),
                            "max" to (eq?.bandLevelRange?.get(1)?.toInt() ?: 1500),
                            "bands" to (0 until (eq?.numberOfBands?.toInt() ?: 0)).map { i ->
                                mapOf("frequency" to eq!!.getCenterFreq(i.toShort()) / 1000, "level" to eq.getBandLevel(i.toShort()).toInt())
                            }
                        ))
                    }
                    "effect" -> {
                        val value = call.argument<Number>("value")!!
                        when (call.argument<String>("name")) {
                            "enabled" -> equalizer?.enabled = value.toInt() != 0
                            "band" -> equalizer?.setBandLevel(call.argument<Int>("band")!!.toShort(), value.toInt().toShort())
                            "bass" -> { bass?.enabled = value.toInt() > 0; bass?.setStrength(value.toInt().toShort()) }
                            "virtualizer" -> { virtualizer?.enabled = value.toInt() > 0; virtualizer?.setStrength(value.toInt().toShort()) }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("device", e.message, null) }
        }
    }

    private fun permissionState(): String {
        if (checkSelfPermission(mediaPermission) == PackageManager.PERMISSION_GRANTED) return "granted"
        return if (getPreferences(0).getBoolean("requested", false) && !shouldShowRequestPermissionRationale(mediaPermission)) "permanentlyDenied" else "denied"
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 410) { permissionResult?.success(permissionState()); permissionResult = null }
    }
    @Deprecated("Android activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 411) {
            val result = folderResult ?: return
            folderResult = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) { result.success(null); return }
            try { contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) } catch (_: Exception) { }
            background(result) {
                val root = File(folderDestination ?: throw IllegalStateException("Import destination missing")).apply { mkdirs() }
                copyTree(uri, DocumentsContract.getTreeDocumentId(uri), root, 0)
                root.path
            }
        }
    }
    private fun copyTree(tree: Uri, documentId: String, destination: File, depth: Int) {
        if (depth > 32) return
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, documentId)
        contentResolver.query(children, arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME, DocumentsContract.Document.COLUMN_MIME_TYPE), null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getString(0)
                val name = cursor.getString(1).replace(Regex("[\\\\/:*?\"<>|]"), "_")
                if (cursor.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR) {
                    copyTree(tree, id, File(destination, name).apply { mkdirs() }, depth + 1)
                } else if (formats.contains(name.substringAfterLast('.', "").lowercase())) {
                    val temp = File.createTempFile("import", ".part", cacheDir)
                    try {
                        val digest = MessageDigest.getInstance("SHA-256")
                        contentResolver.openInputStream(DocumentsContract.buildDocumentUriUsingTree(tree, id))!!.use { input ->
                            temp.outputStream().use { output ->
                                val buffer = ByteArray(65536)
                                while (true) {
                                    val count = input.read(buffer)
                                    if (count < 0) break
                                    digest.update(buffer, 0, count); output.write(buffer, 0, count)
                                }
                            }
                        }
                        val hash = digest.digest().joinToString("") { "%02x".format(it) }
                        // Same content is imported once, regardless of its original filename.
                        val target = File(destination, "$hash-${name.takeLast(100)}")
                        if (!target.exists()) temp.copyTo(target)
                    } finally { temp.delete() }
                }
            }
        }
    }
    private fun scanMusic(): List<Map<String, Any?>> {
        if (permissionState() != "granted") throw SecurityException("Audio permission is required")
        val output = mutableListOf<Map<String, Any?>>()
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val columns = arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.DISPLAY_NAME, MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST, MediaStore.Audio.Media.ALBUM, MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE, MediaStore.Audio.Media.DATE_ADDED, MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DATE_MODIFIED)
        contentResolver.query(collection, columns, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1) ?: continue
                val format = name.substringAfterLast('.', "").lowercase()
                if (format !in formats) continue
                val uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
                // MediaStore can retain a row after a file is removed outside
                // its provider. Do not expose stale rows as available music.
                try {
                    val descriptor = contentResolver.openFileDescriptor(uri, "r") ?: continue
                    descriptor.close()
                } catch (_: java.io.FileNotFoundException) { continue }
                val path = cursor.getString(8) ?: ""
                val row = mutableMapOf<String, Any?>(
                    "id" to uri.toString(), "filePath" to uri.toString(), "fileName" to name,
                    "title" to (cursor.getString(2) ?: name.substringBeforeLast('.')),
                    "artist" to clean(cursor.getString(3), "Unknown artist"),
                    "album" to clean(cursor.getString(4), "Unknown album"),
                    "duration" to cursor.getLong(5), "fileSize" to cursor.getLong(6),
                    "dateAdded" to cursor.getLong(7)*1000, "fileFormat" to format.uppercase(),
                    "folder" to (File(path).parent ?: "Device music"), "genre" to "Uncategorized"
                )
                val reader = MediaMetadataRetriever()
                try {
                    reader.setDataSource(this, uri)
                    row["title"] = clean(reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE), row["title"] as String)
                    row["artist"] = clean(reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST), row["artist"] as String)
                    row["album"] = clean(reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM), row["album"] as String)
                    row["duration"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: row["duration"]
                    row["genre"] = clean(reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE), "Uncategorized")
                    row["bitrate"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)?.toIntOrNull()
                    row["releaseYear"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)?.toIntOrNull()
                    row["trackNumber"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_CD_TRACK_NUMBER)?.substringBefore('/')?.toIntOrNull()
                    if (Build.VERSION.SDK_INT >= 31) row["sampleRate"] = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_SAMPLERATE)?.toIntOrNull()
                    val artwork = File(filesDir, "artwork/${cursor.getLong(0)}-${cursor.getLong(6)}-${cursor.getLong(9)}.jpg")
                    if (!artwork.exists()) {
                        reader.embeddedPicture?.let { bytes -> artwork.parentFile!!.mkdirs(); artwork.writeBytes(bytes) }
                    }
                    if (artwork.exists()) row["artworkPath"] = artwork.path
                } catch (_: Exception) {
                    // Preserve discoverable files even when optional metadata cannot be decoded.
                } finally { reader.release() }
                output.add(row)
            }
        } ?: throw IllegalStateException("Device storage is unavailable. Try again after unlocking the device.")
        return output
    }
    private fun clean(value: String?, fallback: String) = if (value.isNullOrBlank() || value == "<unknown>") fallback else value
    private fun background(result: MethodChannel.Result, operation: () -> Any?) {
        worker.execute {
            try { val value = operation(); runOnUiThread { result.success(value) } }
            catch (e: Exception) { runOnUiThread { result.error("storage", e.message, null) } }
        }
    }
    private fun releaseEffects() { equalizer?.release(); bass?.release(); virtualizer?.release(); equalizer=null; bass=null; virtualizer=null }
    override fun onDestroy() {
        // Audio effects belong to the playback session; keep them while the service is playing.
        if (isFinishing) releaseEffects()
        super.onDestroy()
    }
}
