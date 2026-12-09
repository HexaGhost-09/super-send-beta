package com.supersend.app

import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.HttpURLConnection
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.Socket
import java.net.URL
import java.net.URLDecoder
import java.net.URLEncoder
import java.util.UUID
import java.util.concurrent.CompletableFuture
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class WifiTransferEngine(
    private val context: Context,
    private val deviceNameProvider: () -> String,
    private val emit: (Map<String, Any?>) -> Unit
) {
    companion object {
        private const val BEACON_PORT = 45455
        private const val PREFERRED_HTTP_PORT = 45456
        private const val NSD_TYPE = "_supersend._tcp."
        private const val BUFFER_SIZE = 512 * 1024
        private const val PEER_TTL_MS = 6500L
    }

    data class PeerInfo(
        val endpointId: String,
        val deviceId: String,
        val name: String,
        val ip: String,
        val port: Int,
        var lastSeenMs: Long
    )

    data class StagedFile(
        val name: String,
        val uri: Uri,
        val size: Long,
        val mimeType: String
    )

    private val deviceId: String by lazy {
        val prefs = context.getSharedPreferences("super_send_identity", Context.MODE_PRIVATE)
        prefs.getString("device_id", null) ?: UUID.randomUUID().toString().also {
            prefs.edit().putString("device_id", it).apply()
        }
    }

    private val executor = Executors.newCachedThreadPool()
    private val serverRunning = AtomicBoolean(false)
    private val discoveryActive = AtomicBoolean(false)
    private val advertisingActive = AtomicBoolean(false)
    private val transferCancelled = AtomicBoolean(false)

    private var serverSocket: ServerSocket? = null
    private var serverPort: Int = PREFERRED_HTTP_PORT
    private var udpSocket: DatagramSocket? = null
    private var multicastLock: WifiManager.MulticastLock? = null

    private val nsdManager: NsdManager? by lazy {
        context.getSystemService(Context.NSD_SERVICE) as? NsdManager
    }
    private var nsdRegistrationListener: NsdManager.RegistrationListener? = null
    private var nsdDiscoveryListener: NsdManager.DiscoveryListener? = null

    private val discoveredPeers = ConcurrentHashMap<String, PeerInfo>()
    private val pendingPairFutures = ConcurrentHashMap<String, CompletableFuture<Boolean>>()
    private val activeSessions = ConcurrentHashMap<String, PeerInfo>()
    private var stagedWebFiles: List<StagedFile> = emptyList()

    fun ensureServerStarted(): Int {
        if (serverRunning.get() && serverSocket != null && !serverSocket!!.isClosed) {
            return serverPort
        }
        synchronized(this) {
            if (serverRunning.get() && serverSocket != null && !serverSocket!!.isClosed) {
                return serverPort
            }
            val socket = try {
                ServerSocket().apply {
                    reuseAddress = true
                    bind(InetSocketAddress(PREFERRED_HTTP_PORT))
                }
            } catch (_: Exception) {
                ServerSocket().apply {
                    reuseAddress = true
                    bind(InetSocketAddress(0))
                }
            }
            serverSocket = socket
            serverPort = socket.localPort
            serverRunning.set(true)
            executor.execute { acceptLoop(socket) }
            return serverPort
        }
    }

    fun getConnectionInfo(): Map<String, Any> {
        val port = ensureServerStarted()
        val ip = getLocalIpv4Addresses().firstOrNull() ?: "127.0.0.1"
        return mapOf(
            "ip" to ip,
            "port" to port,
            "deviceName" to deviceNameProvider(),
            "webShareUrl" to "http://$ip:$port/share"
        )
    }

    fun stageWebShare(files: List<Map<String, String>>): Map<String, Any> {
        val port = ensureServerStarted()
        stagedWebFiles = files.map { item ->
            StagedFile(
                name = item["name"] ?: "Shared-file",
                uri = Uri.parse(item["uri"] ?: throw IllegalArgumentException("Missing file URI")),
                size = item["size"]?.toLongOrNull() ?: 0L,
                mimeType = item["mimeType"] ?: "application/octet-stream"
            )
        }
        val ip = getLocalIpv4Addresses().firstOrNull() ?: "127.0.0.1"
        return mapOf(
            "url" to "http://$ip:$port/share",
            "ip" to ip,
            "port" to port,
            "fileCount" to stagedWebFiles.size
        )
    }

    fun startReceiving() {
        ensureServerStarted()
        advertisingActive.set(true)
        startBeaconSubsystem()
        registerNsd()
    }

    fun startDiscovery() {
        ensureServerStarted()
        discoveryActive.set(true)
        discoveredPeers.clear()
        startBeaconSubsystem()
        discoverNsd()
    }

    fun stopNearby() {
        advertisingActive.set(false)
        discoveryActive.set(false)
        unregisterNsd()
        stopNsdDiscovery()
        stopBeaconSubsystem()
    }

    fun connect(endpointId: String) {
        val peer = discoveredPeers[endpointId]
        if (peer == null) {
            emit(mapOf("event" to "connectionFailed", "message" to "Device is no longer reachable."))
            return
        }
        pairWithPeer(peer.ip, peer.port, peer.name)
    }

    fun connectDirect(address: String) {
        val trimmed = address.trim()
        if (trimmed.isEmpty()) {
            emit(mapOf("event" to "connectionFailed", "message" to "Enter a valid IP address."))
            return
        }
        val clean = trimmed.removePrefix("http://").removePrefix("https://").substringBefore("/")
        val parts = clean.split(":")
        val ip = parts[0]
        val port = parts.getOrNull(1)?.toIntOrNull() ?: PREFERRED_HTTP_PORT
        pairWithPeer(ip, port, ip)
    }

    private fun pairWithPeer(ip: String, port: Int, fallbackName: String) {
        val localPort = ensureServerStarted()
        val code = (1000..9999).random().toString()
        val endpointId = "$ip:$port"
        emit(
            mapOf(
                "event" to "connectionRequest",
                "endpointId" to endpointId,
                "name" to fallbackName,
                "digits" to code,
                "outgoing" to true
            )
        )
        executor.execute {
            try {
                val url = URL("http://$ip:$port/pair")
                val conn = (url.openConnection() as HttpURLConnection).apply {
                    requestMethod = "POST"
                    connectTimeout = 6000
                    readTimeout = 48000
                    doOutput = true
                    setRequestProperty("Content-Type", "application/json; charset=utf-8")
                }
                val payload = JSONObject().apply {
                    put("deviceId", deviceId)
                    put("name", deviceNameProvider())
                    put("port", localPort)
                    put("code", code)
                }.toString().toByteArray(Charsets.UTF_8)
                conn.outputStream.use { it.write(payload) }

                val status = conn.responseCode
                val body = (if (status in 200..299) conn.inputStream else conn.errorStream)
                    ?.bufferedReader()?.readText().orEmpty()
                conn.disconnect()

                if (status !in 200..299) {
                    emit(mapOf("event" to "connectionFailed", "message" to "Peer rejected or failed ($status)."))
                    return@execute
                }
                val json = JSONObject(body)
                if (!json.optBoolean("accepted", false)) {
                    emit(mapOf("event" to "connectionFailed", "message" to "Connection was declined."))
                    return@execute
                }
                val peerName = json.optString("name", fallbackName).ifBlank { fallbackName }
                val peerId = json.optString("deviceId", endpointId)
                val peerInfo = PeerInfo(endpointId, peerId, peerName, ip, port, System.currentTimeMillis())
                activeSessions[endpointId] = peerInfo
                emit(
                    mapOf(
                        "event" to "connected",
                        "endpointId" to endpointId,
                        "name" to peerName,
                        "ip" to ip,
                        "port" to port,
                        "transport" to "Wi-Fi High-Speed"
                    )
                )
            } catch (e: Exception) {
                emit(mapOf("event" to "connectionFailed", "message" to (e.localizedMessage ?: "Could not connect over Wi-Fi.")))
            }
        }
    }

    fun acceptConnection(endpointId: String) {
        pendingPairFutures.remove(endpointId)?.complete(true)
    }

    fun rejectConnection(endpointId: String) {
        pendingPairFutures.remove(endpointId)?.complete(false)
    }

    fun disconnect(endpointId: String) {
        transferCancelled.set(true)
        activeSessions.remove(endpointId)
        pendingPairFutures.remove(endpointId)?.complete(false)
        emit(mapOf("event" to "disconnected", "endpointId" to endpointId))
    }

    fun sendFiles(endpointId: String, files: List<Map<String, String>>) {
        val peer = activeSessions[endpointId] ?: discoveredPeers[endpointId]
        if (peer == null) {
            emit(mapOf("event" to "error", "message" to "Not connected to a Wi-Fi device."))
            return
        }
        transferCancelled.set(false)
        executor.execute {
            val totalFiles = files.size
            val totalAllBytes = files.sumOf { it["size"]?.toLongOrNull() ?: 0L }
            var totalSentAll = 0L

            for ((index, item) in files.withIndex()) {
                if (transferCancelled.get()) break
                val name = item["name"] ?: "Shared-file"
                val uri = Uri.parse(item["uri"] ?: continue)
                val declaredSize = item["size"]?.toLongOrNull() ?: 0L
                val mimeType = item["mimeType"] ?: "application/octet-stream"

                try {
                    val pfd = context.contentResolver.openFileDescriptor(uri, "r")
                    val actualSize = pfd?.statSize?.takeIf { it > 0 } ?: declaredSize
                    pfd?.close()

                    val input = context.contentResolver.openInputStream(uri)
                        ?: throw IllegalStateException("Cannot read $name")

                    val url = URL("http://${peer.ip}:${peer.port}/upload")
                    val conn = (url.openConnection() as HttpURLConnection).apply {
                        requestMethod = "POST"
                        connectTimeout = 8000
                        readTimeout = 30000
                        doOutput = true
                        if (actualSize > 0) {
                            setFixedLengthStreamingMode(actualSize)
                        } else {
                            setChunkedStreamingMode(BUFFER_SIZE)
                        }
                        setRequestProperty("Content-Type", "application/octet-stream")
                        setRequestProperty("X-File-Name", URLEncoder.encode(name, "UTF-8"))
                        setRequestProperty("X-File-Size", actualSize.toString())
                        setRequestProperty("X-Mime-Type", mimeType)
                        setRequestProperty("X-Peer-Name", URLEncoder.encode(deviceNameProvider(), "UTF-8"))
                    }

                    val startNs = System.nanoTime()
                    var lastEmitNs = startNs
                    var sentFileBytes = 0L
                    val buffer = ByteArray(BUFFER_SIZE)

                    input.use { src ->
                        BufferedOutputStream(conn.outputStream, BUFFER_SIZE).use { out ->
                            while (!transferCancelled.get()) {
                                val read = src.read(buffer)
                                if (read <= 0) break
                                out.write(buffer, 0, read)
                                sentFileBytes += read
                                totalSentAll += read

                                val nowNs = System.nanoTime()
                                if (nowNs - lastEmitNs >= 120_000_000L) {
                                    val elapsedSec = ((nowNs - startNs) / 1_000_000_000.0).coerceAtLeast(0.001)
                                    val speedBps = (sentFileBytes / elapsedSec).toLong()
                                    emit(
                                        mapOf(
                                            "event" to "transferProgress",
                                            "direction" to "outgoing",
                                            "fileName" to name,
                                            "fileIndex" to index + 1,
                                            "fileCount" to totalFiles,
                                            "bytesTransferred" to if (totalAllBytes > 0) totalSentAll else sentFileBytes,
                                            "totalBytes" to if (totalAllBytes > 0) totalAllBytes else actualSize,
                                            "speedBytesPerSec" to speedBps
                                        )
                                    )
                                    lastEmitNs = nowNs
                                }
                            }
                            out.flush()
                        }
                    }

                    val code = conn.responseCode
                    conn.disconnect()
                    if (code !in 200..299) {
                        throw IllegalStateException("Receiver returned HTTP $code for $name")
                    }

                    val elapsedSec = ((System.nanoTime() - startNs) / 1_000_000_000.0).coerceAtLeast(0.001)
                    val finalSpeed = (sentFileBytes / elapsedSec).toLong()
                    emit(
                        mapOf(
                            "event" to "fileSent",
                            "name" to name,
                            "uri" to uri.toString(),
                            "size" to sentFileBytes,
                            "mimeType" to mimeType,
                            "peerName" to peer.name,
                            "speedBytesPerSec" to finalSpeed
                        )
                    )
                } catch (e: Exception) {
                    emit(mapOf("event" to "error", "message" to "Could not send $name: ${e.localizedMessage}"))
                    return@execute
                }
            }

            if (!transferCancelled.get()) {
                emit(mapOf("event" to "transferComplete", "fileCount" to totalFiles, "totalBytes" to totalSentAll))
            }
        }
    }

    private fun acceptLoop(socket: ServerSocket) {
        while (serverRunning.get() && !socket.isClosed) {
            try {
                val client = socket.accept()
                client.tcpNoDelay = true
                client.receiveBufferSize = BUFFER_SIZE
                client.sendBufferSize = BUFFER_SIZE
                executor.execute { handleHttpClient(client) }
            } catch (_: Exception) {
                if (!serverRunning.get() || socket.isClosed) break
            }
        }
    }

    private fun handleHttpClient(socket: Socket) {
        socket.use { s ->
            val input = BufferedInputStream(s.getInputStream(), BUFFER_SIZE)
            val output = BufferedOutputStream(s.getOutputStream(), BUFFER_SIZE)

            val requestLine = readLineCrlf(input) ?: return
            val parts = requestLine.split(" ")
            if (parts.size < 2) return
            val method = parts[0].uppercase()
            val path = parts[1].substringBefore("?")

            val headers = mutableMapOf<String, String>()
            while (true) {
                val line = readLineCrlf(input) ?: break
                if (line.isEmpty()) break
                val idx = line.indexOf(':')
                if (idx > 0) {
                    headers[line.substring(0, idx).trim().lowercase()] = line.substring(idx + 1).trim()
                }
            }

            when {
                method == "GET" && path == "/info" -> {
                    val json = JSONObject().apply {
                        put("deviceId", deviceId)
                        put("name", deviceNameProvider())
                        put("port", serverPort)
                        put("protocol", "SuperSend-WiFi/1.0")
                    }.toString()
                    writeHttpResponse(output, 200, "application/json; charset=utf-8", json.toByteArray(Charsets.UTF_8))
                }

                method == "GET" && path == "/share" -> {
                    val html = buildWebShareHtml()
                    writeHttpResponse(output, 200, "text/html; charset=utf-8", html.toByteArray(Charsets.UTF_8))
                }

                method == "GET" && path.startsWith("/download/") -> {
                    val idx = path.removePrefix("/download/").toIntOrNull()
                    val staged = if (idx != null && idx in stagedWebFiles.indices) stagedWebFiles[idx] else null
                    if (staged == null) {
                        writeHttpResponse(output, 404, "text/plain", "File not found".toByteArray())
                        return
                    }
                    streamStagedFile(output, staged)
                }

                method == "POST" && path == "/pair" -> {
                    val len = headers["content-length"]?.toIntOrNull() ?: 0
                    val bodyBytes = readFixedBytes(input, len)
                    val json = JSONObject(String(bodyBytes, Charsets.UTF_8))
                    val remoteId = json.optString("deviceId", UUID.randomUUID().toString())
                    val remoteName = json.optString("name", "Wi-Fi Device")
                    val remotePort = json.optInt("port", PREFERRED_HTTP_PORT)
                    val code = json.optString("code", "----")
                    val remoteIp = (s.remoteSocketAddress as? InetSocketAddress)?.address?.hostAddress ?: "unknown"
                    val endpointId = "$remoteIp:$remotePort"

                    val future = CompletableFuture<Boolean>()
                    pendingPairFutures[endpointId] = future
                    emit(
                        mapOf(
                            "event" to "connectionRequest",
                            "endpointId" to endpointId,
                            "name" to remoteName,
                            "digits" to code,
                            "outgoing" to false
                        )
                    )

                    val accepted = try {
                        future.get(45, TimeUnit.SECONDS)
                    } catch (_: Exception) {
                        false
                    } finally {
                        pendingPairFutures.remove(endpointId)
                    }

                    if (accepted) {
                        activeSessions[endpointId] = PeerInfo(endpointId, remoteId, remoteName, remoteIp, remotePort, System.currentTimeMillis())
                        emit(
                            mapOf(
                                "event" to "connected",
                                "endpointId" to endpointId,
                                "name" to remoteName,
                                "ip" to remoteIp,
                                "port" to remotePort,
                                "transport" to "Wi-Fi High-Speed"
                            )
                        )
                    }

                    val resp = JSONObject().apply {
                        put("accepted", accepted)
                        put("deviceId", deviceId)
                        put("name", deviceNameProvider())
                    }.toString()
                    writeHttpResponse(output, 200, "application/json; charset=utf-8", resp.toByteArray(Charsets.UTF_8))
                }

                method == "POST" && path == "/upload" -> {
                    val contentLength = headers["content-length"]?.toLongOrNull() ?: -1L
                    val encodedName = headers["x-file-name"] ?: "Shared-file"
                    val fileName = try {
                        URLDecoder.decode(encodedName, "UTF-8").ifBlank { "Shared-file" }
                    } catch (_: Exception) {
                        encodedName
                    }
                    val peerName = try {
                        URLDecoder.decode(headers["x-peer-name"] ?: "Wi-Fi Device", "UTF-8")
                    } catch (_: Exception) {
                        "Wi-Fi Device"
                    }
                    val mimeType = headers["x-mime-type"]
                        ?: MimeTypeMap.getSingleton().getMimeTypeFromExtension(fileName.substringAfterLast('.', "").lowercase())
                        ?: "application/octet-stream"

                    if (contentLength < 0) {
                        writeHttpResponse(output, 411, "text/plain", "Content-Length required".toByteArray())
                        return
                    }

                    val savedUri = saveIncomingStream(input, contentLength, fileName, mimeType)
                    val ok = JSONObject().apply {
                        put("saved", true)
                        put("name", fileName)
                        put("uri", savedUri.toString())
                    }.toString()
                    writeHttpResponse(output, 200, "application/json; charset=utf-8", ok.toByteArray(Charsets.UTF_8))
                    emit(
                        mapOf(
                            "event" to "fileReceived",
                            "name" to fileName,
                            "uri" to savedUri.toString(),
                            "size" to contentLength,
                            "mimeType" to mimeType,
                            "peerName" to peerName
                        )
                    )
                }

                else -> {
                    writeHttpResponse(output, 404, "text/plain", "Not Found".toByteArray())
                }
            }
        }
    }

    private fun saveIncomingStream(
        input: InputStream,
        totalBytes: Long,
        rawName: String,
        mimeType: String
    ): Uri {
        val safeName = rawName.replace(Regex("[/\\\\:*?\"<>|]"), "_").ifBlank { "Shared-file" }
        val startNs = System.nanoTime()
        var lastEmitNs = startNs
        var received = 0L
        val buffer = ByteArray(BUFFER_SIZE)

        val copyStream: (OutputStream) -> Unit = { dest ->
            BufferedOutputStream(dest, BUFFER_SIZE).use { out ->
                while (received < totalBytes) {
                    val toRead = minOf(buffer.size.toLong(), totalBytes - received).toInt()
                    val read = input.read(buffer, 0, toRead)
                    if (read <= 0) break
                    out.write(buffer, 0, read)
                    received += read
                    val nowNs = System.nanoTime()
                    if (nowNs - lastEmitNs >= 120_000_000L || received == totalBytes) {
                        val elapsedSec = ((nowNs - startNs) / 1_000_000_000.0).coerceAtLeast(0.001)
                        val speedBps = (received / elapsedSec).toLong()
                        emit(
                            mapOf(
                                "event" to "transferProgress",
                                "direction" to "incoming",
                                "fileName" to safeName,
                                "bytesTransferred" to received,
                                "totalBytes" to totalBytes,
                                "speedBytesPerSec" to speedBps
                            )
                        )
                        lastEmitNs = nowNs
                    }
                }
                out.flush()
            }
        }

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Super Send")
            }
            val uri = context.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create destination file")
            context.contentResolver.openOutputStream(uri)?.use(copyStream)
                ?: throw IllegalStateException("Could not write destination file")
            uri
        } else {
            val dir = File(context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), "Super Send").apply { mkdirs() }
            val dest = File(dir, safeName)
            FileOutputStream(dest).use(copyStream)
            Uri.fromFile(dest)
        }
    }

    private fun streamStagedFile(output: BufferedOutputStream, staged: StagedFile) {
        val pfd = context.contentResolver.openFileDescriptor(staged.uri, "r")
        val size = pfd?.statSize?.takeIf { it > 0 } ?: staged.size
        pfd?.close()

        val encoded = URLEncoder.encode(staged.name, "UTF-8").replace("+", "%20")
        val header = buildString {
            append("HTTP/1.1 200 OK\r\n")
            append("Content-Type: ${staged.mimeType}\r\n")
            if (size > 0) append("Content-Length: $size\r\n")
            append("Content-Disposition: attachment; filename*=UTF-8''$encoded\r\n")
            append("Connection: close\r\n\r\n")
        }
        output.write(header.toByteArray(Charsets.UTF_8))
        context.contentResolver.openInputStream(staged.uri)?.use { src ->
            val buf = ByteArray(BUFFER_SIZE)
            while (true) {
                val r = src.read(buf)
                if (r <= 0) break
                output.write(buf, 0, r)
            }
        }
        output.flush()
    }

    private fun buildWebShareHtml(): String {
        val items = stagedWebFiles.mapIndexed { idx, file ->
            val sizeLabel = formatBytesHuman(file.size)
            val safeName = file.name.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
            """<a class="item" href="/download/$idx"><div class="meta"><div class="name">$safeName</div><div class="size">$sizeLabel</div></div><span class="btn">Download</span></a>"""
        }.joinToString("\n")
        return """
            <!doctype html>
            <html>
            <head>
              <meta charset="utf-8" />
              <meta name="viewport" content="width=device-width,initial-scale=1" />
              <title>Super Send — High-Speed Wi-Fi Share</title>
              <style>
                body{font-family:-apple-system,BlinkMacSystemFont,Inter,sans-serif;background:#0b1426;color:#fff;margin:0;padding:24px;}
                .wrap{max-width:520px;margin:0 auto;}
                h1{font-size:24px;margin:0 0 6px;}
                p{color:#9b9ba6;margin:0 0 20px;font-size:14px;}
                .item{display:flex;align-items:center;justify-content:space-between;background:rgba(255,255,255,0.08);border:1px solid rgba(255,255,255,0.14);border-radius:16px;padding:14px 16px;margin-bottom:10px;text-decoration:none;color:#fff;}
                .name{font-weight:600;font-size:15px;word-break:break-word;}
                .size{color:#9b9ba6;font-size:12px;margin-top:4px;}
                .btn{background:#0a84ff;color:#fff;padding:8px 14px;border-radius:10px;font-size:13px;font-weight:600;margin-left:12px;white-space:nowrap;}
              </style>
            </head>
            <body>
              <div class="wrap">
                <h1>Super Send</h1>
                <p>Shared from ${deviceNameProvider()} over Wi-Fi High-Speed</p>
                ${if (items.isEmpty()) "<p>No files staged yet.</p>" else items}
              </div>
            </body>
            </html>
        """.trimIndent()
    }

    private fun startBeaconSubsystem() {
        if (udpSocket != null && !udpSocket!!.isClosed) return
        try {
            val wifi = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (multicastLock == null && wifi != null) {
                multicastLock = wifi.createMulticastLock("SuperSendBeacon").apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }
            val sock = DatagramSocket(null).apply {
                reuseAddress = true
                broadcast = true
                soTimeout = 1500
                bind(InetSocketAddress(BEACON_PORT))
            }
            udpSocket = sock

            executor.execute {
                val buf = ByteArray(2048)
                while ((discoveryActive.get() || advertisingActive.get()) && !sock.isClosed) {
                    try {
                        val packet = DatagramPacket(buf, buf.size)
                        sock.receive(packet)
                        val text = String(packet.data, 0, packet.length, Charsets.UTF_8)
                        val json = JSONObject(text)
                        val peerDevId = json.optString("deviceId", "")
                        if (peerDevId.isBlank() || peerDevId == deviceId) continue
                        val peerName = json.optString("name", "Super Send Device")
                        val peerPort = json.optInt("port", PREFERRED_HTTP_PORT)
                        val ip = packet.address.hostAddress ?: continue
                        val endpointId = "$ip:$peerPort"
                        val now = System.currentTimeMillis()
                        val existing = discoveredPeers[endpointId]
                        discoveredPeers[endpointId] = PeerInfo(endpointId, peerDevId, peerName, ip, peerPort, now)
                        if (existing == null || existing.name != peerName) {
                            emit(
                                mapOf(
                                    "event" to "deviceFound",
                                    "endpointId" to endpointId,
                                    "name" to peerName,
                                    "ip" to ip,
                                    "port" to peerPort,
                                    "transport" to "Wi-Fi"
                                )
                            )
                        }
                    } catch (_: Exception) {
                        // Timeout or socket closed
                    }
                    pruneStalePeers()
                }
            }

            executor.execute {
                while ((discoveryActive.get() || advertisingActive.get()) && !sock.isClosed) {
                    try {
                        val beacon = JSONObject().apply {
                            put("deviceId", deviceId)
                            put("name", deviceNameProvider())
                            put("port", serverPort)
                            put("role", if (advertisingActive.get()) "receiver" else "sender")
                        }.toString().toByteArray(Charsets.UTF_8)
                        for (bcast in getBroadcastAddresses()) {
                            try {
                                sock.send(DatagramPacket(beacon, beacon.size, bcast, BEACON_PORT))
                            } catch (_: Exception) {
                            }
                        }
                    } catch (_: Exception) {
                    }
                    try {
                        Thread.sleep(1200)
                    } catch (_: InterruptedException) {
                        break
                    }
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun pruneStalePeers() {
        val now = System.currentTimeMillis()
        val iterator = discoveredPeers.entries.iterator()
        while (iterator.hasNext()) {
            val entry = iterator.next()
            if (now - entry.value.lastSeenMs > PEER_TTL_MS) {
                iterator.remove()
                emit(mapOf("event" to "deviceLost", "endpointId" to entry.key))
            }
        }
    }

    private fun stopBeaconSubsystem() {
        try {
            udpSocket?.close()
        } catch (_: Exception) {
        }
        udpSocket = null
        try {
            if (multicastLock?.isHeld == true) multicastLock?.release()
        } catch (_: Exception) {
        }
        multicastLock = null
    }

    private fun registerNsd() {
        val mgr = nsdManager ?: return
        if (nsdRegistrationListener != null) return
        val info = NsdServiceInfo().apply {
            serviceName = deviceNameProvider()
            serviceType = NSD_TYPE
            port = serverPort
        }
        val listener = object : NsdManager.RegistrationListener {
            override fun onServiceRegistered(serviceInfo: NsdServiceInfo) {}
            override fun onRegistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
            override fun onServiceUnregistered(serviceInfo: NsdServiceInfo) {}
            override fun onUnregistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
        }
        nsdRegistrationListener = listener
        try {
            mgr.registerService(info, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
            nsdRegistrationListener = null
        }
    }

    private fun unregisterNsd() {
        val mgr = nsdManager ?: return
        val listener = nsdRegistrationListener ?: return
        nsdRegistrationListener = null
        try {
            mgr.unregisterService(listener)
        } catch (_: Exception) {
        }
    }

    private fun discoverNsd() {
        val mgr = nsdManager ?: return
        if (nsdDiscoveryListener != null) return
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) {}
            override fun onServiceFound(service: NsdServiceInfo) {
                if (service.serviceName == deviceNameProvider()) return
                @Suppress("DEPRECATION")
                mgr.resolveService(service, object : NsdManager.ResolveListener {
                    override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
                    override fun onServiceResolved(resolved: NsdServiceInfo) {
                        @Suppress("DEPRECATION")
                        val ip = resolved.host?.hostAddress ?: return
                        if (ip in getLocalIpv4Addresses()) return
                        val endpointId = "$ip:${resolved.port}"
                        val peerName = resolved.serviceName
                        val existing = discoveredPeers[endpointId]
                        discoveredPeers[endpointId] = PeerInfo(
                            endpointId, peerName, peerName, ip, resolved.port, System.currentTimeMillis()
                        )
                        if (existing == null) {
                            emit(
                                mapOf(
                                    "event" to "deviceFound",
                                    "endpointId" to endpointId,
                                    "name" to peerName,
                                    "ip" to ip,
                                    "port" to resolved.port,
                                    "transport" to "Wi-Fi mDNS"
                                )
                            )
                        }
                    }
                })
            }
            override fun onServiceLost(service: NsdServiceInfo) {}
            override fun onDiscoveryStopped(serviceType: String) {}
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {}
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
        }
        nsdDiscoveryListener = listener
        try {
            mgr.discoverServices(NSD_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
            nsdDiscoveryListener = null
        }
    }

    private fun stopNsdDiscovery() {
        val mgr = nsdManager ?: return
        val listener = nsdDiscoveryListener ?: return
        nsdDiscoveryListener = null
        try {
            mgr.stopServiceDiscovery(listener)
        } catch (_: Exception) {
        }
    }

    private fun getLocalIpv4Addresses(): List<String> {
        val result = mutableListOf<String>()
        try {
            val interfaces = NetworkInterface.getNetworkInterfaces() ?: return result
            while (interfaces.hasMoreElements()) {
                val iface = interfaces.nextElement()
                if (!iface.isUp || iface.isLoopback) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        addr.hostAddress?.let { result.add(it) }
                    }
                }
            }
        } catch (_: Exception) {
        }
        return result
    }

    private fun getBroadcastAddresses(): List<InetAddress> {
        val result = mutableSetOf<InetAddress>()
        try {
            result.add(InetAddress.getByName("255.255.255.255"))
            val interfaces = NetworkInterface.getNetworkInterfaces() ?: return result.toList()
            while (interfaces.hasMoreElements()) {
                val iface = interfaces.nextElement()
                if (!iface.isUp || iface.isLoopback) continue
                for (ifaceAddr in iface.interfaceAddresses) {
                    ifaceAddr.broadcast?.let { result.add(it) }
                }
            }
        } catch (_: Exception) {
        }
        return result.toList()
    }

    private fun readLineCrlf(input: InputStream): String? {
        val out = ByteArrayOutputStream()
        while (true) {
            val b = input.read()
            if (b == -1) return if (out.size() == 0) null else out.toString("UTF-8")
            if (b == '\n'.code) break
            if (b != '\r'.code) out.write(b)
        }
        return out.toString("UTF-8")
    }

    private fun readFixedBytes(input: InputStream, length: Int): ByteArray {
        if (length <= 0) return ByteArray(0)
        val data = ByteArray(length)
        var offset = 0
        while (offset < length) {
            val read = input.read(data, offset, length - offset)
            if (read <= 0) break
            offset += read
        }
        return if (offset == length) data else data.copyOf(offset)
    }

    private fun writeHttpResponse(output: BufferedOutputStream, status: Int, contentType: String, body: ByteArray) {
        val statusText = when (status) {
            200 -> "OK"
            404 -> "Not Found"
            411 -> "Length Required"
            else -> "Error"
        }
        val header = "HTTP/1.1 $status $statusText\r\nContent-Type: $contentType\r\nContent-Length: ${body.size}\r\nConnection: close\r\n\r\n"
        output.write(header.toByteArray(Charsets.UTF_8))
        output.write(body)
        output.flush()
    }

    private fun formatBytesHuman(bytes: Long): String {
        if (bytes < 1024) return "$bytes B"
        val kb = bytes / 1024.0
        if (kb < 1024) return "${kb.toInt()} KB"
        val mb = kb / 1024.0
        if (mb < 1024) return String.format("%.1f MB", mb)
        return String.format("%.2f GB", mb / 1024.0)
    }

    fun destroy() {
        stopNearby()
        serverRunning.set(false)
        try {
            serverSocket?.close()
        } catch (_: Exception) {
        }
        executor.shutdownNow()
    }
}
