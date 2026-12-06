package com.supersend.app

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.content.ContentValues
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
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import androidx.core.view.WindowCompat
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.ConcurrentHashMap

class MainActivity : FlutterActivity() {
    private val channelName = "com.supersend.app/platform"
    private val serviceId = "com.supersend.app"
    private var pendingFileResult: MethodChannel.Result? = null
    private val pickFilesRequest = 4207
    private val pickFolderRequest = 4209
    private val bluetoothEnableRequest = 4210
    private var pendingBluetoothAction: (() -> Unit)? = null
    private var pendingBluetoothResult: MethodChannel.Result? = null
    private var pendingFolderResult: MethodChannel.Result? = null
    private val nearbyPermissionRequest = 4208
    private var permissionAction: (() -> Unit)? = null
    private var permissionResult: MethodChannel.Result? = null
    private var eventSink: EventChannel.EventSink? = null
    private val incomingPayloads = ConcurrentHashMap<Long, Payload>()
    private val completedIncomingPayloads = ConcurrentHashMap<Long, Payload>()
    private val incomingFileNames = ConcurrentHashMap<Long, String>()
    private val outgoingDescriptors = ConcurrentHashMap<Long, android.os.ParcelFileDescriptor>()
    private val connectedEndpoints = ConcurrentHashMap.newKeySet<String>()
    private val connectionsClient by lazy { Nearby.getConnectionsClient(this) }

    private fun emit(event: Map<String, Any?>) { runOnUiThread { eventSink?.success(event) } }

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
                "getInstalledApps" -> try { result.success(loadLaunchableApps()) } catch (e: Exception) { result.error("APP_QUERY_FAILED", e.message, null) }
                "getDeviceName" -> try { result.success(deviceDisplayName()) } catch (e: Exception) { result.error("DEVICE_NAME_FAILED", e.message, null) }
                "getStorageInfo" -> try {
                    val stats = StatFs(Environment.getDataDirectory().absolutePath)
                    val total = stats.totalBytes
                    val available = stats.availableBytes.coerceAtMost(total)
                    result.success(mapOf("totalBytes" to total, "availableBytes" to available, "usedBytes" to (total - available)))
                } catch (e: Exception) { result.error("STORAGE_INFO_FAILED", e.localizedMessage, null) }
                "getAppApk" -> try {
                    val packageName = call.argument<String>("packageName") ?: throw IllegalArgumentException("Missing package name")
                    result.success(collectAppApk(packageName))
                } catch (e: Exception) { result.error("APK_EXPORT_FAILED", e.localizedMessage, null) }
                "openUrl" -> try {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank() || !(url.startsWith("https://") || url.startsWith("http://"))) result.error("INVALID_URL", "A valid web link is required.", null)
                    else { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))); result.success(true) }
                } catch (e: Exception) { result.error("OPEN_URL_FAILED", e.localizedMessage, null) }
                "pickFiles" -> openFilePicker(result)
                "pickPhotos" -> openFilePicker(result, "image/*")
                "browseFolder" -> openOrListFolder(result)
                "startReceiving" -> withNearbyPermissions(result) {
                    connectionsClient.startAdvertising(deviceDisplayName(), serviceId, connectionCallback,
                        AdvertisingOptions.Builder().setStrategy(Strategy.P2P_POINT_TO_POINT).build())
                        .addOnSuccessListener { result.success(true) }.addOnFailureListener { result.error("ADVERTISE_FAILED", it.localizedMessage, null) }
                }
                "startDiscovery" -> withNearbyPermissions(result) {
                    connectionsClient.startDiscovery(serviceId, discoveryCallback,
                        DiscoveryOptions.Builder().setStrategy(Strategy.P2P_POINT_TO_POINT).build())
                        .addOnSuccessListener { result.success(true) }.addOnFailureListener { result.error("DISCOVERY_FAILED", it.localizedMessage, null) }
                }
                "connect" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) result.error("INVALID_DEVICE", "Missing device identifier", null)
                    else connectionsClient.requestConnection(deviceDisplayName(), id, connectionCallback)
                        .addOnSuccessListener { result.success(true) }.addOnFailureListener { result.error("CONNECT_FAILED", it.localizedMessage, null) }
                }
                "acceptConnection" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) result.error("INVALID_DEVICE", "Missing device identifier", null)
                    else connectionsClient.acceptConnection(id, payloadCallback).addOnSuccessListener { result.success(true) }
                        .addOnFailureListener { result.error("ACCEPT_FAILED", it.localizedMessage, null) }
                }
                "rejectConnection" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) result.error("INVALID_DEVICE", "Missing device identifier", null)
                    else connectionsClient.rejectConnection(id).addOnSuccessListener { result.success(true) }
                        .addOnFailureListener { result.error("REJECT_FAILED", it.localizedMessage, null) }
                }
                "sendFiles" -> sendFiles(call, result)
                "disconnect" -> {
                    val id = call.argument<String>("endpointId")
                    if (id.isNullOrBlank()) result.error("INVALID_DEVICE", "Missing device identifier", null)
                    else { connectionsClient.disconnectFromEndpoint(id); result.success(true) }
                }
                "stopNearby" -> { connectionsClient.stopAdvertising(); connectionsClient.stopDiscovery(); result.success(true) }
                else -> result.notImplemented()
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.supersend.app/transfer_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { eventSink = events }
                override fun onCancel(arguments: Any?) { eventSink = null }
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
            mapOf("name" to destination.name, "uri" to uri.toString(), "size" to destination.length(), "mimeType" to "application/vnd.android.package-archive")
        }
    }

    private fun openOrListFolder(result: MethodChannel.Result) {
        val saved = getSharedPreferences("super_send_files", MODE_PRIVATE).getString("tree_uri", null)
        if (!saved.isNullOrBlank()) {
            try { result.success(listFolderFiles(Uri.parse(saved))) }
            catch (e: Exception) { result.error("FOLDER_READ_FAILED", e.localizedMessage, null) }
            return
        }
        if (pendingFolderResult != null) { result.error("PICKER_BUSY", "A folder picker is already open", null); return }
        pendingFolderResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        try { startActivityForResult(intent, pickFolderRequest) }
        catch (e: Exception) { pendingFolderResult = null; result.error("FOLDER_PICKER_UNAVAILABLE", e.localizedMessage, null) }
    }

    private fun listFolderFiles(treeUri: Uri): List<Map<String, Any>> {
        val root = DocumentFile.fromTreeUri(this, treeUri) ?: throw IllegalStateException("Selected folder is unavailable")
        if (!root.canRead()) throw SecurityException("Folder access was not granted")
        return root.listFiles().filter { it.isFile && it.canRead() }
            .sortedByDescending { it.lastModified() }
            .map { fileDetails(it.uri) + mapOf("isDirectory" to false) }
    }

    private fun openFilePicker(result: MethodChannel.Result, mimeType: String = "*/*") {
        if (pendingFileResult != null) { result.error("PICKER_BUSY", "A file picker is already open", null); return }
        pendingFileResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply { addCategory(Intent.CATEGORY_OPENABLE); type = mimeType; putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true) }
        try { startActivityForResult(intent, pickFilesRequest) } catch (e: Exception) { pendingFileResult = null; result.error("PICKER_UNAVAILABLE", e.message, null) }
    }

    private fun withNearbyPermissions(result: MethodChannel.Result, action: () -> Unit) {
        val required = when {
            Build.VERSION.SDK_INT >= 33 -> arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.NEARBY_WIFI_DEVICES)
            Build.VERSION.SDK_INT >= 31 -> arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_ADVERTISE)
            else -> arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        val missing = required.filter { ContextCompat.checkSelfPermission(this, it) != android.content.pm.PackageManager.PERMISSION_GRANTED }
        if (missing.isEmpty()) ensureBluetoothEnabled(result, action)
        else if (permissionResult != null) result.error("PERMISSION_BUSY", "A nearby permission request is already active", null)
        else { permissionAction = { ensureBluetoothEnabled(result, action) }; permissionResult = result; ActivityCompat.requestPermissions(this, missing.toTypedArray(), nearbyPermissionRequest) }
    }

    private fun ensureBluetoothEnabled(result: MethodChannel.Result, action: () -> Unit) {
        val adapter = BluetoothAdapter.getDefaultAdapter()
        if (adapter == null) {
            result.error("BLUETOOTH_UNAVAILABLE", "This device does not support Bluetooth discovery.", null)
        } else if (adapter.isEnabled) {
            action()
        } else {
            pendingBluetoothAction = action
            pendingBluetoothResult = result
            try { startActivityForResult(Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE), bluetoothEnableRequest) }
            catch (e: Exception) {
                pendingBluetoothAction = null
                pendingBluetoothResult = null
                result.error("BLUETOOTH_ENABLE_FAILED", e.localizedMessage, null)
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != nearbyPermissionRequest) return
        val result = permissionResult
        val action = permissionAction
        permissionResult = null; permissionAction = null
        if (grantResults.isNotEmpty() && grantResults.all { it == android.content.pm.PackageManager.PERMISSION_GRANTED }) action?.invoke()
        else result?.error("PERMISSION_DENIED", "Nearby device permissions are required.", null)
    }

    private val discoveryCallback = object : EndpointDiscoveryCallback() {
        override fun onEndpointFound(endpointId: String, info: DiscoveredEndpointInfo) {
            // Nearby discovery can report this app instance when advertising and scanning overlap.
            if (info.endpointName == deviceDisplayName()) return
            emit(mapOf("event" to "deviceFound", "endpointId" to endpointId, "name" to info.endpointName))
        }
        override fun onEndpointLost(endpointId: String) { emit(mapOf("event" to "deviceLost", "endpointId" to endpointId)) }
    }

    private val connectionCallback = object : ConnectionLifecycleCallback() {
        override fun onConnectionInitiated(endpointId: String, info: ConnectionInfo) {
            emit(mapOf("event" to "connectionRequest", "endpointId" to endpointId, "name" to info.endpointName, "digits" to info.authenticationDigits))
        }
        override fun onConnectionResult(endpointId: String, resolution: ConnectionResolution) {
            if (resolution.status.statusCode == ConnectionsStatusCodes.STATUS_OK) {
                connectedEndpoints.add(endpointId); emit(mapOf("event" to "connected", "endpointId" to endpointId))
            } else emit(mapOf("event" to "connectionFailed", "message" to "Connection failed. Please try again."))
        }
        override fun onDisconnected(endpointId: String) {
            connectedEndpoints.remove(endpointId); emit(mapOf("event" to "disconnected", "endpointId" to endpointId))
        }
    }

    private val payloadCallback = object : PayloadCallback() {
        override fun onPayloadReceived(endpointId: String, payload: Payload) {
            when (payload.type) {
                Payload.Type.FILE -> {
                    incomingPayloads[payload.id] = payload
                    emit(mapOf("event" to "payloadStarted", "payloadId" to payload.id, "name" to "File"))
                }
                Payload.Type.BYTES -> {
                    val metadata = payload.asBytes()?.toString(Charsets.UTF_8)
                    val separator = metadata?.indexOf(':') ?: -1
                    if (separator > 0) {
                        val fileId = metadata!!.substring(0, separator).toLongOrNull()
                        val fileName = metadata.substring(separator + 1).takeIf { it.isNotBlank() }
                        if (fileId != null && fileName != null) {
                            incomingFileNames[fileId] = fileName
                            processCompletedIncomingPayload(fileId)
                        }
                    }
                    payload.close()
                }
                else -> payload.close()
            }
        }
        override fun onPayloadTransferUpdate(endpointId: String, update: PayloadTransferUpdate) {
            val incoming = incomingPayloads.containsKey(update.payloadId) || completedIncomingPayloads.containsKey(update.payloadId)
            emit(mapOf("event" to "transferProgress", "direction" to if (incoming) "incoming" else "outgoing",
                "payloadId" to update.payloadId, "bytesTransferred" to update.bytesTransferred, "totalBytes" to update.totalBytes, "status" to update.status))
            when (update.status) {
                PayloadTransferUpdate.Status.SUCCESS -> {
                    val payload = incomingPayloads.remove(update.payloadId)
                    if (payload != null) {
                        completedIncomingPayloads[update.payloadId] = payload
                        processCompletedIncomingPayload(update.payloadId)
                    }
                    outgoingDescriptors.remove(update.payloadId)?.close()
                    if (!incoming) emit(mapOf("event" to "transferComplete", "payloadId" to update.payloadId))
                }
                PayloadTransferUpdate.Status.FAILURE -> {
                    incomingPayloads.remove(update.payloadId)?.close()
                    completedIncomingPayloads.remove(update.payloadId)?.close()
                    incomingFileNames.remove(update.payloadId)
                    outgoingDescriptors.remove(update.payloadId)?.close()
                    emit(mapOf("event" to "error", "message" to "A file could not be transferred."))
                }
                PayloadTransferUpdate.Status.CANCELED -> {
                    incomingPayloads.remove(update.payloadId)?.close()
                    completedIncomingPayloads.remove(update.payloadId)?.close()
                    incomingFileNames.remove(update.payloadId)
                    outgoingDescriptors.remove(update.payloadId)?.close()
                }
                else -> Unit
            }
        }
    }

    private fun processCompletedIncomingPayload(payloadId: Long) {
        val payload = completedIncomingPayloads[payloadId] ?: return
        val name = incomingFileNames[payloadId] ?: return
        if (completedIncomingPayloads.remove(payloadId, payload)) {
            incomingFileNames.remove(payloadId)
            saveIncomingPayload(payload, name)
        }
    }

    private fun sendFiles(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        val endpointId = call.argument<String>("endpointId")
        val files = call.argument<List<Map<String, String>>>("files") ?: emptyList()
        if (endpointId.isNullOrBlank() || !connectedEndpoints.contains(endpointId)) { result.error("NOT_CONNECTED", "Connect to a nearby device first.", null); return }
        if (files.isEmpty()) { result.error("NO_FILES", "Select at least one file.", null); return }
        try {
            var count = 0
            files.forEach { item ->
                val name = item["name"] ?: "Shared-file"
                val uri = Uri.parse(item["uri"] ?: throw IllegalArgumentException("Missing file URI"))
                val descriptor = contentResolver.openFileDescriptor(uri, "r") ?: throw IllegalStateException("Cannot read $name")
                val payload = Payload.fromFile(descriptor)
                payload.setFileName(name)
                outgoingDescriptors[payload.id] = descriptor
                val metadata = Payload.fromBytes("${payload.id}:$name".toByteArray(Charsets.UTF_8))
                // Send the filename metadata first. Only enqueue the file payload after
                // Nearby confirms the metadata payload was accepted, so the receiver can
                // associate the incoming file with its real filename reliably.
                connectionsClient.sendPayload(endpointId, metadata)
                    .addOnSuccessListener {
                        connectionsClient.sendPayload(endpointId, payload)
                            .addOnFailureListener { error ->
                                outgoingDescriptors.remove(payload.id)?.close()
                                emit(mapOf("event" to "error", "message" to "Could not send $name: ${error.localizedMessage}"))
                            }
                    }
                    .addOnFailureListener { error ->
                        outgoingDescriptors.remove(payload.id)?.close()
                        emit(mapOf("event" to "error", "message" to "Could not send file details for $name: ${error.localizedMessage}"))
                    }
                count++
            }
            result.success(count)
        } catch (e: Exception) { result.error("SEND_FAILED", e.localizedMessage, null) }
    }

    private fun saveIncomingPayload(payload: Payload, name: String) {
        Thread {
            try {
                val received = payload.asFile() ?: throw IllegalStateException("Nearby did not provide a received file")
                val receivedUri = received.asUri() ?: throw IllegalStateException("Nearby did not provide a received file URI")
                val input = contentResolver.openInputStream(receivedUri) ?: throw IllegalStateException("Cannot open received file")
                val mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substringAfterLast('.', "").lowercase()) ?: "application/octet-stream"
                var savedUri: Uri?
                input.use { source ->
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        val values = ContentValues().apply {
                            put(MediaStore.Downloads.DISPLAY_NAME, name)
                            put(MediaStore.Downloads.MIME_TYPE, mime)
                            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Super Send")
                        }
                        savedUri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                        val destination = savedUri ?: throw IllegalStateException("Could not create destination file")
                        contentResolver.openOutputStream(destination)?.use { source.copyTo(it) } ?: throw IllegalStateException("Could not write destination file")
                    } else {
                        val directory = File(getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), "Super Send")
                        directory.mkdirs()
                        val destination = File(directory, name)
                        FileOutputStream(destination).use { source.copyTo(it) }
                        savedUri = Uri.fromFile(destination)
                    }
                }
                payload.close()
                emit(mapOf("event" to "fileReceived", "name" to name, "uri" to savedUri.toString()))
            } catch (e: Exception) {
                payload.close(); emit(mapOf("event" to "error", "message" to "Could not save received file: ${e.localizedMessage}"))
            }
        }.start()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == bluetoothEnableRequest) {
            val callback = pendingBluetoothResult
            val action = pendingBluetoothAction
            pendingBluetoothResult = null
            pendingBluetoothAction = null
            if (resultCode == RESULT_OK && BluetoothAdapter.getDefaultAdapter()?.isEnabled == true) action?.invoke()
            else callback?.error("BLUETOOTH_DISABLED", "Bluetooth is needed for nearby device discovery. Enable it and try again.", null)
            return
        }
        if (requestCode == pickFolderRequest) {
            val callback = pendingFolderResult ?: return
            pendingFolderResult = null
            val treeUri = data?.data
            if (resultCode != RESULT_OK || treeUri == null) { callback.success(emptyList<Map<String, Any>>()); return }
            try {
                val flags = (data?.flags ?: 0) and (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                contentResolver.takePersistableUriPermission(treeUri, flags)
                getSharedPreferences("super_send_files", MODE_PRIVATE).edit().putString("tree_uri", treeUri.toString()).apply()
                callback.success(listFolderFiles(treeUri))
            } catch (e: Exception) { callback.error("FOLDER_READ_FAILED", e.localizedMessage, null) }
            return
        }
        if (requestCode != pickFilesRequest) return
        val callback = pendingFileResult ?: return
        pendingFileResult = null
        if (resultCode != RESULT_OK || data == null) { callback.success(emptyList<Map<String, Any>>()); return }
        try {
            val uris = mutableListOf<Uri>()
            data.clipData?.let { clip -> for (index in 0 until clip.itemCount) uris.add(clip.getItemAt(index).uri) } ?: data.data?.let { uris.add(it) }
            callback.success(uris.distinct().map { fileDetails(it) })
        } catch (e: Exception) { callback.error("FILE_READ_FAILED", e.message, null) }
    }

    private fun fileDetails(uri: Uri): Map<String, Any> {
        var name = uri.lastPathSegment ?: "File"; var size = 0L
        val cursor: Cursor? = contentResolver.query(uri, null, null, null, null)
        cursor?.use { val n = it.getColumnIndex(OpenableColumns.DISPLAY_NAME); val s = it.getColumnIndex(OpenableColumns.SIZE)
            if (it.moveToFirst()) { if (n >= 0) name = it.getString(n) ?: name; if (s >= 0 && !it.isNull(s)) size = it.getLong(s) } }
        return mapOf("name" to name, "uri" to uri.toString(), "size" to size, "mimeType" to (contentResolver.getType(uri) ?: "application/octet-stream"))
    }

    @Suppress("DEPRECATION")
    private fun loadLaunchableApps(): List<Map<String, Any>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(intent, 0).filter { it.activityInfo.packageName != packageName }
            .distinctBy { it.activityInfo.packageName }.mapNotNull { info ->
                try { mapOf("name" to info.loadLabel(packageManager).toString(), "packageName" to info.activityInfo.packageName, "icon" to drawableToBytes(info.loadIcon(packageManager))) }
                catch (_: Exception) { null }
            }.sortedBy { it["name"].toString().lowercase() }
    }

    private fun drawableToBytes(drawable: Drawable): ByteArray {
        val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, 96, 96); drawable.draw(Canvas(bitmap))
        val output = java.io.ByteArrayOutputStream(); bitmap.compress(Bitmap.CompressFormat.PNG, 100, output); bitmap.recycle()
        return output.toByteArray()
    }

    override fun onDestroy() {
        connectionsClient.stopAdvertising(); connectionsClient.stopDiscovery(); connectionsClient.stopAllEndpoints()
        incomingPayloads.values.forEach { it.close() }
        completedIncomingPayloads.values.forEach { it.close() }
        outgoingDescriptors.values.forEach { it.close() }
        super.onDestroy()
    }
}
