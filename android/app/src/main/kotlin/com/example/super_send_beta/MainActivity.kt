package com.supersend.app

import android.content.Intent
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.StatFs
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.supersend.app/platform"
    private var pendingFileResult: MethodChannel.Result? = null
    private val pickFilesRequest = 4207
    private val pickFolderRequest = 4209
    private var pendingFolderResult: MethodChannel.Result? = null
    private var eventSink: EventChannel.EventSink? = null

    private val wifiEngine by lazy {
        WifiTransferEngine(this, { deviceDisplayName() }, { event -> emit(event) })
    }

    private fun emit(event: Map<String, Any?>) {
        runOnUiThread { eventSink?.success(event) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
            window.isStatusBarContrastEnforced = false
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledApps" -> try {
                    result.success(loadLaunchableApps())
                } catch (e: Exception) {
                    result.error("APP_QUERY_FAILED", e.message, null)
                }
                "getDeviceName" -> try {
                    result.success(deviceDisplayName())
                } catch (e: Exception) {
                    result.error("DEVICE_NAME_FAILED", e.message, null)
                }
                "getStorageInfo" -> try {
                    val stats = StatFs(Environment.getDataDirectory().absolutePath)
                    val total = stats.totalBytes
                    val available = stats.availableBytes.coerceAtMost(total)
                    result.success(
                        mapOf(
                            "totalBytes" to total,
                            "availableBytes" to available,
                            "usedBytes" to (total - available)
                        )
                    )
                } catch (e: Exception) {
                    result.error("STORAGE_INFO_FAILED", e.localizedMessage, null)
                }
                "getAppApk" -> try {
                    val packageName = call.argument<String>("packageName")
                        ?: throw IllegalArgumentException("Missing package name")
                    result.success(collectAppApk(packageName))
                } catch (e: Exception) {
                    result.error("APK_EXPORT_FAILED", e.localizedMessage, null)
                }
                "openUrl" -> try {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank() || !(url.startsWith("https://") || url.startsWith("http://"))) {
                        result.error("INVALID_URL", "A valid web link is required.", null)
                    } else {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                        result.success(true)
                    }
                } catch (e: Exception) {
                    result.error("OPEN_URL_FAILED", e.localizedMessage, null)
                }
                "openFile" -> try {
                    val uriStr = call.argument<String>("uri")
                        ?: throw IllegalArgumentException("Missing file URI")
                    val uri = Uri.parse(uriStr)
                    val mime = call.argument<String>("mimeType")
                        ?: contentResolver.getType(uri)
                        ?: MimeTypeMap.getSingleton().getMimeTypeFromExtension(
                            uriStr.substringAfterLast('.', "").lowercase()
                        )
                        ?: "*/*"
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, mime)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivity(Intent.createChooser(intent, "Open with"))
                    result.success(true)
                } catch (e: Exception) {
                    result.error("OPEN_FILE_FAILED", e.localizedMessage, null)
                }
                "pickFiles" -> openFilePicker(result)
                "pickPhotos" -> openFilePicker(result, "image/*")
                "browseFolder" -> openOrListFolder(result)
                "getConnectionInfo" -> try {
                    result.success(wifiEngine.getConnectionInfo())
                } catch (e: Exception) {
                    result.error("INFO_FAILED", e.localizedMessage, null)
                }
                "stageWebShare" -> try {
                    val files = call.argument<List<Map<String, String>>>("files") ?: emptyList()
                    if (files.isEmpty()) {
                        result.error("NO_FILES", "Select at least one file.", null)
                    } else {
                        result.success(wifiEngine.stageWebShare(files))
                    }
                } catch (e: Exception) {
                    result.error("WEB_SHARE_FAILED", e.localizedMessage, null)
                }
                "startReceiving" -> try {
                    wifiEngine.startReceiving()
                    result.success(true)
                } catch (e: Exception) {
                    result.error("RECEIVE_FAILED", e.localizedMessage, null)
                }
                "startDiscovery" -> try {
                    wifiEngine.startDiscovery()
                    result.success(true)
                } catch (e: Exception) {
                    result.error("DISCOVERY_FAILED", e.localizedMessage, null)
                }
                "connect" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) {
                        result.error("INVALID_DEVICE", "Missing device identifier", null)
                    } else {
                        wifiEngine.connect(id)
                        result.success(true)
                    }
                }
                "connectDirect" -> {
                    val address = call.argument<String>("address")
                    if (address.isNullOrBlank()) {
                        result.error("INVALID_ADDRESS", "Enter an IP address (e.g. 192.168.43.1)", null)
                    } else {
                        wifiEngine.connectDirect(address)
                        result.success(true)
                    }
                }
                "acceptConnection" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) {
                        result.error("INVALID_DEVICE", "Missing device identifier", null)
                    } else {
                        wifiEngine.acceptConnection(id)
                        result.success(true)
                    }
                }
                "rejectConnection" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) {
                        result.error("INVALID_DEVICE", "Missing device identifier", null)
                    } else {
                        wifiEngine.rejectConnection(id)
                        result.success(true)
                    }
                }
                "sendFiles" -> {
                    val id = call.argument<String>("endpointId")
                    val files = call.argument<List<Map<String, String>>>("files") ?: emptyList()
                    if (id.isNullOrBlank()) {
                        result.error("NOT_CONNECTED", "Connect to a Wi-Fi device first.", null)
                    } else if (files.isEmpty()) {
                        result.error("NO_FILES", "Select at least one file.", null)
                    } else {
                        wifiEngine.sendFiles(id, files)
                        result.success(files.size)
                    }
                }
                "disconnect" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) {
                        result.error("INVALID_DEVICE", "Missing device identifier", null)
                    } else {
                        wifiEngine.disconnect(id)
                        result.success(true)
                    }
                }
                "stopNearby" -> {
                    wifiEngine.stopNearby()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.supersend.app/transfer_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }

    private fun deviceDisplayName(): String {
        val prefs = getSharedPreferences("super_send_identity", MODE_PRIVATE)
        val existing = prefs.getString("device_name", null)
        if (!existing.isNullOrBlank()) return existing
        val first = listOf("Nova", "Silent", "Swift", "Cosmic", "Silver", "Arctic", "Lunar", "Velvet", "Solar", "Rapid", "Misty", "Neon")
        val second = listOf("Falcon", "Raven", "Comet", "Orion", "Atlas", "Cobra", "Phoenix", "Voyager", "Pioneer", "Drifter", "Sparrow", "Cipher")
        val generated = "${first.random()}${second.random()}-${(1000..9999).random()}"
        prefs.edit().putString("device_name", generated).apply()
        return generated
    }

    private fun collectAppApk(packageName: String): List<Map<String, Any>> {
        val appInfo = packageManager.getApplicationInfo(packageName, 0)
        val label = packageManager.getApplicationLabel(appInfo).toString()
            .replace(Regex("[^A-Za-z0-9._ -]"), "").trim().ifBlank { packageName }
        val sources = listOf(appInfo.sourceDir) + appInfo.splitSourceDirs.orEmpty()
        val exportDir = File(cacheDir, "shared_apks").apply { mkdirs() }
        val safePackage = packageName.replace(Regex("[^A-Za-z0-9._-]"), "_").take(50)
        return sources.mapIndexed { index, sourcePath ->
            val source = File(sourcePath)
            if (!source.exists() || !source.isFile) throw IllegalStateException("An APK component is unavailable")
            val suffix = if (index == 0) "base" else "split_$index"
            val destination = File(exportDir, "${safePackage}_${label.take(30)}_$suffix.apk")
            source.inputStream().use { input -> FileOutputStream(destination).use { output -> input.copyTo(output) } }
            val uri = FileProvider.getUriForFile(this, "com.supersend.app.fileprovider", destination)
            mapOf(
                "name" to destination.name,
                "uri" to uri.toString(),
                "size" to destination.length(),
                "mimeType" to "application/vnd.android.package-archive"
            )
        }
    }

    private fun openOrListFolder(result: MethodChannel.Result) {
        val saved = getSharedPreferences("super_send_files", MODE_PRIVATE).getString("tree_uri", null)
        if (!saved.isNullOrBlank()) {
            try {
                result.success(listFolderFiles(Uri.parse(saved)))
            } catch (e: Exception) {
                result.error("FOLDER_READ_FAILED", e.localizedMessage, null)
            }
            return
        }
        if (pendingFolderResult != null) {
            result.error("PICKER_BUSY", "A folder picker is already open", null)
            return
        }
        pendingFolderResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        try {
            startActivityForResult(intent, pickFolderRequest)
        } catch (e: Exception) {
            pendingFolderResult = null
            result.error("FOLDER_PICKER_UNAVAILABLE", e.localizedMessage, null)
        }
    }

    private fun listFolderFiles(treeUri: Uri): List<Map<String, Any>> {
        val root = DocumentFile.fromTreeUri(this, treeUri) ?: throw IllegalStateException("Selected folder is unavailable")
        if (!root.canRead()) throw SecurityException("Folder access was not granted")
        return root.listFiles().filter { it.isFile && it.canRead() }
            .sortedByDescending { it.lastModified() }
            .map { fileDetails(it.uri) + mapOf("isDirectory" to false) }
    }

    private fun openFilePicker(result: MethodChannel.Result, mimeType: String = "*/*") {
        if (pendingFileResult != null) {
            result.error("PICKER_BUSY", "A file picker is already open", null)
            return
        }
        pendingFileResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mimeType
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        try {
            startActivityForResult(intent, pickFilesRequest)
        } catch (e: Exception) {
            pendingFileResult = null
            result.error("PICKER_UNAVAILABLE", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pickFolderRequest) {
            val callback = pendingFolderResult ?: return
            pendingFolderResult = null
            val treeUri = data?.data
            if (resultCode != RESULT_OK || treeUri == null) {
                callback.success(emptyList<Map<String, Any>>())
                return
            }
            try {
                val flags = (data?.flags ?: 0) and (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                contentResolver.takePersistableUriPermission(treeUri, flags)
                getSharedPreferences("super_send_files", MODE_PRIVATE).edit().putString("tree_uri", treeUri.toString()).apply()
                callback.success(listFolderFiles(treeUri))
            } catch (e: Exception) {
                callback.error("FOLDER_READ_FAILED", e.localizedMessage, null)
            }
            return
        }
        if (requestCode != pickFilesRequest) return
        val callback = pendingFileResult ?: return
        pendingFileResult = null
        if (resultCode != RESULT_OK || data == null) {
            callback.success(emptyList<Map<String, Any>>())
            return
        }
        try {
            val uris = mutableListOf<Uri>()
            data.clipData?.let { clip ->
                for (index in 0 until clip.itemCount) uris.add(clip.getItemAt(index).uri)
            } ?: data.data?.let { uris.add(it) }
            callback.success(uris.distinct().map { fileDetails(it) })
        } catch (e: Exception) {
            callback.error("FILE_READ_FAILED", e.message, null)
        }
    }

    private fun fileDetails(uri: Uri): Map<String, Any> {
        var name = uri.lastPathSegment ?: "File"
        var size = 0L
        val cursor: Cursor? = contentResolver.query(uri, null, null, null, null)
        cursor?.use {
            val n = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val s = it.getColumnIndex(OpenableColumns.SIZE)
            if (it.moveToFirst()) {
                if (n >= 0) name = it.getString(n) ?: name
                if (s >= 0 && !it.isNull(s)) size = it.getLong(s)
            }
        }
        return mapOf(
            "name" to name,
            "uri" to uri.toString(),
            "size" to size,
            "mimeType" to (contentResolver.getType(uri) ?: "application/octet-stream")
        )
    }

    @Suppress("DEPRECATION")
    private fun loadLaunchableApps(): List<Map<String, Any>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(intent, 0)
            .filter { it.activityInfo.packageName != packageName }
            .distinctBy { it.activityInfo.packageName }
            .mapNotNull { info ->
                try {
                    mapOf(
                        "name" to info.loadLabel(packageManager).toString(),
                        "packageName" to info.activityInfo.packageName,
                        "icon" to drawableToBytes(info.loadIcon(packageManager))
                    )
                } catch (_: Exception) {
                    null
                }
            }.sortedBy { it["name"].toString().lowercase() }
    }

    private fun drawableToBytes(drawable: Drawable): ByteArray {
        val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, 96, 96)
        drawable.draw(Canvas(bitmap))
        val output = java.io.ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
        bitmap.recycle()
        return output.toByteArray()
    }

    override fun onDestroy() {
        wifiEngine.destroy()
        super.onDestroy()
    }
}
