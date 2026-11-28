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
import android.provider.OpenableColumns
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.supersend.app/platform"
    private var pendingFileResult: MethodChannel.Result? = null
    private val pickFilesRequest = 4207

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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInstalledApps" -> try {
                        result.success(loadLaunchableApps())
                    } catch (exception: Exception) {
                        result.error("APP_QUERY_FAILED", exception.message, null)
                    }
                    "pickFiles" -> {
                        if (pendingFileResult != null) {
                            result.error("PICKER_BUSY", "A file picker is already open", null)
                        } else {
                            pendingFileResult = result
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                            }
                            try {
                                startActivityForResult(intent, pickFilesRequest)
                            } catch (exception: Exception) {
                                pendingFileResult = null
                                result.error("PICKER_UNAVAILABLE", exception.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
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
            val files = uris.distinct().map { uri -> fileDetails(uri) }
            callback.success(files)
        } catch (exception: Exception) {
            callback.error("FILE_READ_FAILED", exception.message, null)
        }
    }

    private fun fileDetails(uri: Uri): Map<String, Any> {
        var name = uri.lastPathSegment ?: "File"
        var size = 0L
        val cursor: Cursor? = contentResolver.query(uri, null, null, null, null)
        cursor?.use {
            val nameIndex = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val sizeIndex = it.getColumnIndex(OpenableColumns.SIZE)
            if (it.moveToFirst()) {
                if (nameIndex >= 0) name = it.getString(nameIndex) ?: name
                if (sizeIndex >= 0 && !it.isNull(sizeIndex)) size = it.getLong(sizeIndex)
            }
        }
        return mapOf(
            "name" to name,
            "uri" to uri.toString(),
            "size" to size,
            "mimeType" to (contentResolver.getType(uri) ?: "application/octet-stream"),
        )
    }

    @Suppress("DEPRECATION")
    private fun loadLaunchableApps(): List<Map<String, Any>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val activities = packageManager.queryIntentActivities(intent, 0)
        return activities
            .filter { it.activityInfo.packageName != packageName }
            .distinctBy { it.activityInfo.packageName }
            .mapNotNull { info ->
                try {
                    mapOf(
                        "name" to info.loadLabel(packageManager).toString(),
                        "packageName" to info.activityInfo.packageName,
                        "icon" to drawableToBytes(info.loadIcon(packageManager)),
                    )
                } catch (_: Exception) { null }
            }
            .sortedBy { it["name"].toString().lowercase() }
    }

    private fun drawableToBytes(drawable: Drawable): ByteArray {
        val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, 96, 96)
        drawable.draw(Canvas(bitmap))
        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
        bitmap.recycle()
        return output.toByteArray()
    }
}
