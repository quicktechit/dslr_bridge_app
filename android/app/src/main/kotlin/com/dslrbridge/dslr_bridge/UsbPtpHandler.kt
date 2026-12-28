package com.dslrbridge.dslr_bridge

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors

/**
 * Raw PTP-over-USB transport (USB interface class 6 = Still Image).
 *
 * Dart owns all PTP logic (OpenSession, GetObjectHandles, GetObject, ...);
 * this class only claims the interface, sends command containers and reads
 * data/response containers through bulk endpoints.
 */
class UsbPtpHandler(
    private val activity: Activity,
    private val channel: MethodChannel
) : MethodChannel.MethodCallHandler {

    private val usb = activity.getSystemService(Context.USB_SERVICE) as UsbManager
    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var connection: UsbDeviceConnection? = null
    private var claimed: UsbInterface? = null
    private var inEndpoint: UsbEndpoint? = null
    private var outEndpoint: UsbEndpoint? = null
    private var transactionId = 0
    @Volatile private var eventsRunning = false
    private var eventThread: Thread? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "listDevices" -> result.success(listDevices())
            "connect" -> connect(call.argument<String>("deviceId"), result)
            "transact" -> transact(call, result)
            "disconnect" -> {
                worker.execute { disconnect() }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // ---- device discovery & permission ------------------------------------

    private fun isPtp(device: UsbDevice): Boolean {
        for (i in 0 until device.interfaceCount) {
            val itf = device.getInterface(i)
            // Explicitly check for Still Image Class 6 (USB_CLASS_STILL_IMAGE = 6) or PTP/MTP bulk endpoint interfaces
            if (itf.interfaceClass == UsbConstants.USB_CLASS_STILL_IMAGE ||
                (itf.interfaceClass == 255 && hasBulkEndpoints(itf)) ||
                hasBulkEndpoints(itf)) {
                return true
            }
        }
        return false
    }

    private fun hasBulkEndpoints(itf: UsbInterface): Boolean {
        var hasIn = false
        var hasOut = false
        for (e in 0 until itf.endpointCount) {
            val ep = itf.getEndpoint(e)
            if (ep.type == UsbConstants.USB_ENDPOINT_XFER_BULK) {
                if (ep.direction == UsbConstants.USB_DIR_IN) hasIn = true
                if (ep.direction == UsbConstants.USB_DIR_OUT) hasOut = true
            }
        }
        return hasIn && hasOut
    }

    private fun listDevices(): List<Map<String, Any?>> =
        usb.deviceList.values.filter { isPtp(it) }.map {
            mapOf(
                "id" to it.deviceName,
                "name" to (it.productName ?: it.deviceName),
                "vendorId" to it.vendorId,
                "productId" to it.productId
            )
        }

    private fun connect(deviceId: String?, result: MethodChannel.Result) {
        val device = usb.deviceList[deviceId]
        if (device == null) {
            result.error("NO_DEVICE", "The camera is no longer connected.", null)
            return
        }
        if (usb.hasPermission(device)) {
            open(device, result)
            return
        }

        val action = "$ACTION_PERMISSION.${activity.packageName}"
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                activity.unregisterReceiver(this)
                val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                if (granted) {
                    open(device, result)
                } else {
                    result.error("PERMISSION_DENIED", "USB permission was denied.", null)
                }
            }
        }
        ContextCompat.registerReceiver(
            activity, receiver, IntentFilter(action), ContextCompat.RECEIVER_NOT_EXPORTED
        )
        // The system fills in extras, so the PendingIntent has to be mutable on Android 12+.
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val pending = PendingIntent.getBroadcast(
            activity, 0, Intent(action).setPackage(activity.packageName), flags
        )
        usb.requestPermission(device, pending)
    }

    private fun open(device: UsbDevice, result: MethodChannel.Result) {
        disconnect()
        val conn = usb.openDevice(device)
        if (conn == null) {
            result.error("OPEN_FAILED", "Could not open the USB device.", null)
            return
        }
        var ptp: UsbInterface? = null
        
        // 1. Prioritize Still Image Class 6 (USB_CLASS_STILL_IMAGE) with bulk endpoints
        for (i in 0 until device.interfaceCount) {
            val itf = device.getInterface(i)
            if (itf.interfaceClass == UsbConstants.USB_CLASS_STILL_IMAGE && hasBulkEndpoints(itf)) {
                ptp = itf
                Log.d("PTP", "Found Still Image Class 6 interface at index $i")
                break
            }
        }

        // 2. Fallback to any interface with bulk endpoints if Still Image Class interface wasn't specifically matched
        if (ptp == null) {
            for (i in 0 until device.interfaceCount) {
                val itf = device.getInterface(i)
                if (hasBulkEndpoints(itf)) {
                    ptp = itf
                    Log.d("PTP", "Found fallback bulk interface at index $i (class: ${itf.interfaceClass})")
                    break
                }
            }
        }

        if (ptp == null || !conn.claimInterface(ptp, true)) {
            conn.close()
            result.error("CLAIM_FAILED", "Could not claim the camera's Still Image Class 6 / PTP interface. Set the camera USB mode to PTP.", null)
            return
        }
        var bulkIn: UsbEndpoint? = null
        var bulkOut: UsbEndpoint? = null
        var eventIn: UsbEndpoint? = null
        for (e in 0 until ptp.endpointCount) {
            val ep = ptp.getEndpoint(e)
            if (ep.type == UsbConstants.USB_ENDPOINT_XFER_BULK) {
                if (ep.direction == UsbConstants.USB_DIR_IN) bulkIn = ep else bulkOut = ep
            } else if (ep.type == UsbConstants.USB_ENDPOINT_XFER_INT &&
                ep.direction == UsbConstants.USB_DIR_IN
            ) {
                eventIn = ep
            }
        }
        if (bulkIn == null || bulkOut == null) {
            conn.releaseInterface(ptp)
            conn.close()
            result.error("NO_ENDPOINTS", "The camera exposes no bulk endpoints.", null)
            return
        }
        connection = conn
        claimed = ptp
        inEndpoint = bulkIn
        outEndpoint = bulkOut
        transactionId = 0
        eventIn?.let { startEventReader(conn, it) }
        result.success(null)
    }

    private fun disconnect() {
        // Stop the event reader before the connection is closed.
        eventsRunning = false
        eventThread?.join(1000)
        eventThread = null

        val conn = connection
        val itf = claimed
        connection = null
        claimed = null
        inEndpoint = null
        outEndpoint = null
        if (conn != null) {
            try {
                if (itf != null) conn.releaseInterface(itf)
            } catch (_: Exception) {
            }
            conn.close()
        }
    }

    // ---- camera events -----------------------------------------------------

    /** Listens on the interrupt endpoint so new shots are reported by the camera. */
    private fun startEventReader(conn: UsbDeviceConnection, ep: UsbEndpoint) {
        eventsRunning = true
        eventThread = Thread {
            val buf = ByteArray(maxOf(64, ep.maxPacketSize))
            while (eventsRunning) {
                val n = conn.bulkTransfer(ep, buf, buf.size, EVENT_TIMEOUT_MS)
                if (n < HEADER_SIZE) { // timeout or nothing useful
                    Thread.sleep(20)
                    continue
                }
                if (readUInt16(buf, 4) != TYPE_EVENT) continue
                val code = readUInt16(buf, 6)
                Log.d("PTP", "event 0x%04X".format(code))
                val count = (minOf(readUInt32(buf, 0).toInt(), n) - HEADER_SIZE) / 4
                val params = List(maxOf(0, count)) {
                    readUInt32(buf, HEADER_SIZE + it * 4).toInt()
                }
                mainHandler.post {
                    channel.invokeMethod("ptpEvent", mapOf("code" to code, "params" to params))
                }
            }
        }.also { it.start() }
    }

    // ---- PTP transactions --------------------------------------------------

    private fun transact(call: MethodCall, result: MethodChannel.Result) {
        val opCode = call.argument<Number>("opCode")!!.toInt()
        val params = (call.argument<List<Number>>("params") ?: emptyList()).map { it.toInt() }
        val savePath = call.argument<String>("saveToPath")
        val payload = call.argument<ByteArray>("payload")

        // USB I/O blocks, so it runs off the main thread (one transaction at a time).
        worker.execute {
            try {
                val reply = runTransaction(opCode, params, savePath, payload)
                mainHandler.post { result.success(reply) }
            } catch (e: Exception) {
                mainHandler.post { result.error("PTP_ERROR", e.message ?: "USB transfer failed", null) }
            }
        }
    }

    private fun runTransaction(
        opCode: Int,
        params: List<Int>,
        savePath: String?,
        payload: ByteArray? = null
    ): Map<String, Any?> {
        val conn = connection ?: throw IOException("Camera is not connected.")
        val epIn = inEndpoint ?: throw IOException("Camera is not connected.")

        // OpenSession is always transaction 0.
        val txId = if (opCode == OP_OPEN_SESSION) { transactionId = 0; 0 } else { ++transactionId }
        Log.d("PTP", "command 0x%04X".format(opCode))
        sendCommand(opCode, txId, params)

        if (payload != null && payload.isNotEmpty()) {
            sendData(opCode, txId, payload)
        }

        val out: OutputStream = if (savePath != null) FileOutputStream(savePath) else ByteArrayOutputStream()
        try {
            val buffer = ByteArray(BUFFER_SIZE)
            var emptyReads = 0
            var lastReported = 0L

            while (true) {
                val n = conn.bulkTransfer(epIn, buffer, buffer.size, READ_TIMEOUT_MS)
                if (n < 0) throw IOException("USB read failed. Is the camera still connected?")
                if (n == 0) { // zero-length packet that terminates a transfer
                    if (++emptyReads > 50) throw IOException("USB transfer stalled.")
                    continue
                }
                emptyReads = 0
                if (n < HEADER_SIZE) throw IOException("Short PTP container.")

                val length = readUInt32(buffer, 0)
                val type = readUInt16(buffer, 4)
                val code = readUInt16(buffer, 6)

                when (type) {
                    TYPE_DATA -> {
                        val unknownLength = length == 0xFFFFFFFFL
                        val total = if (unknownLength) 0L else length - HEADER_SIZE
                        var received = (n - HEADER_SIZE).toLong()
                        out.write(buffer, HEADER_SIZE, n - HEADER_SIZE)

                        var lastRead = n
                        while (if (unknownLength) lastRead % epIn.maxPacketSize == 0 else received < total) {
                            lastRead = conn.bulkTransfer(epIn, buffer, buffer.size, READ_TIMEOUT_MS)
                            if (lastRead < 0) throw IOException("USB read failed during transfer.")
                            if (lastRead == 0) {
                                if (unknownLength) break else continue
                            }
                            out.write(buffer, 0, lastRead)
                            received += lastRead

                            if (savePath != null && received - lastReported >= PROGRESS_STEP) {
                                lastReported = received
                                reportProgress(received, total)
                            }
                        }
                        if (savePath != null) reportProgress(received, if (total > 0) total else received)
                    }
                    TYPE_RESPONSE -> {
                        Log.d("PTP", "response 0x%04X".format(code))
                        val count = ((length - HEADER_SIZE) / 4).toInt()
                        val responseParams = ArrayList<Int>()
                        for (i in 0 until count) {
                            responseParams.add(readUInt32(buffer, HEADER_SIZE + i * 4).toInt())
                        }
                        out.flush()
                        return mapOf(
                            "responseCode" to code,
                            "params" to responseParams,
                            "data" to (out as? ByteArrayOutputStream)?.toByteArray()
                        )
                    }
                    else -> { /* events and unknown containers are ignored */ }
                }
            }
        } finally {
            out.close()
        }
    }

    private fun sendData(opCode: Int, txId: Int, payload: ByteArray) {
        val conn = connection ?: throw IOException("Camera is not connected.")
        val epOut = outEndpoint ?: throw IOException("Camera is not connected.")
        val size = HEADER_SIZE + payload.size
        val bb = ByteBuffer.allocate(size).order(ByteOrder.LITTLE_ENDIAN)
        bb.putInt(size)
        bb.putShort(TYPE_DATA.toShort())
        bb.putShort(opCode.toShort())
        bb.putInt(txId)
        bb.put(payload)
        val bytes = bb.array()
        val written = conn.bulkTransfer(epOut, bytes, bytes.size, WRITE_TIMEOUT_MS)
        if (written != bytes.size) throw IOException("USB data write failed.")
    }

    private fun sendCommand(opCode: Int, txId: Int, params: List<Int>) {
        val conn = connection ?: throw IOException("Camera is not connected.")
        val epOut = outEndpoint ?: throw IOException("Camera is not connected.")
        val size = HEADER_SIZE + params.size * 4
        val bb = ByteBuffer.allocate(size).order(ByteOrder.LITTLE_ENDIAN)
        bb.putInt(size)
        bb.putShort(TYPE_COMMAND.toShort())
        bb.putShort(opCode.toShort())
        bb.putInt(txId)
        params.forEach { bb.putInt(it) }
        val bytes = bb.array()
        val written = conn.bulkTransfer(epOut, bytes, bytes.size, WRITE_TIMEOUT_MS)
        if (written != bytes.size) throw IOException("USB write failed.")
    }

    private fun reportProgress(received: Long, total: Long) {
        mainHandler.post {
            channel.invokeMethod("downloadProgress", mapOf("received" to received, "total" to total))
        }
    }

    private fun readUInt16(b: ByteArray, o: Int): Int =
        (b[o].toInt() and 0xFF) or ((b[o + 1].toInt() and 0xFF) shl 8)

    private fun readUInt32(b: ByteArray, o: Int): Long =
        (b[o].toLong() and 0xFF) or
                ((b[o + 1].toLong() and 0xFF) shl 8) or
                ((b[o + 2].toLong() and 0xFF) shl 16) or
                ((b[o + 3].toLong() and 0xFF) shl 24)

    companion object {
        private const val ACTION_PERMISSION = "com.dslrbridge.USB_PERMISSION"

        private const val HEADER_SIZE = 12
        private const val TYPE_COMMAND = 1
        private const val TYPE_DATA = 2
        private const val TYPE_RESPONSE = 3
        private const val TYPE_EVENT = 4
        private const val EVENT_TIMEOUT_MS = 500
        private const val OP_OPEN_SESSION = 0x1002

        // Multiple of 512 (high speed bulk packet size); 16 KB is the safe
        // per-call limit on older Android versions.
        private const val BUFFER_SIZE = 16384
        private const val READ_TIMEOUT_MS = 15000
        private const val WRITE_TIMEOUT_MS = 5000
        private const val PROGRESS_STEP = 256 * 1024L
    }
}
