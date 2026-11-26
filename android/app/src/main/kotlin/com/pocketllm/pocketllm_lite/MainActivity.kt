package com.pocketllm.pocketllm_lite

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.os.StatFs
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val storageChannel = "pocketllm_lite/storage"
    private val deviceChannel = "pocketllm_lite/device"
    private val ocrChannel = "pocketllm_lite/ocr"
    private val shareChannel = "pocketllm_lite/share"
    private val keepAliveChannel = "pocketllm_lite/keepalive"
    private var shareMethodChannel: MethodChannel? = null
    private var pendingShare: Map<String, Any?>? = null
    private val shareHandler by lazy { ShareIntentHandler(this) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shareHandler.purgeOld()
        // A share that launched the app is parsed once and handed to Dart on
        // request, so URI read permission is used while it is still valid.
        pendingShare = shareHandler.parse(intent)
        setIntent(Intent())
        shareMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannel).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialShare" -> {
                        val share = pendingShare
                        pendingShare = null
                        result.success(share)
                    }
                    "discard" -> {
                        val paths = call.argument<List<String>>("paths") ?: emptyList()
                        shareHandler.discard(paths)
                        result.success(null)
                    }
                    "inboxPath" -> result.success(shareHandler.inboxDirectory().absolutePath)
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, keepAliveChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "start", "update" -> {
                    try {
                        KeepAliveService.start(
                            this,
                            call.argument<String>("title") ?: "PocketLLM Lite",
                            call.argument<String>("text") ?: "Working in the background",
                            call.argument<Int>("progress") ?: -1,
                        )
                        result.success(null)
                    } catch (e: Exception) {
                        // Starting a foreground service can be refused, for
                        // example by background restrictions. The work itself
                        // continues; it just is not protected.
                        result.error("KEEP_ALIVE_ERROR", e.localizedMessage, null)
                    }
                }
                "stop" -> {
                    KeepAliveService.stop(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, storageChannel).setMethodCallHandler { call, result ->
            if (call.method == "getFreeDiskSpace") {
                try {
                    val path = filesDir.absolutePath
                    val stat = StatFs(path)
                    val bytesAvailable = stat.availableBlocksLong * stat.blockSizeLong
                    result.success(bytesAvailable)
                } catch (e: Exception) {
                    result.error("STORAGE_ERROR", e.localizedMessage, null)
                }
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deviceChannel).setMethodCallHandler { call, result ->
            if (call.method != "getProfile") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                val memory = ActivityManager.MemoryInfo()
                activityManager.getMemoryInfo(memory)
                val stat = StatFs(filesDir.absolutePath)
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                val thermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    when (powerManager.currentThermalStatus) {
                        PowerManager.THERMAL_STATUS_NONE -> "none"
                        PowerManager.THERMAL_STATUS_LIGHT -> "light"
                        PowerManager.THERMAL_STATUS_MODERATE -> "moderate"
                        PowerManager.THERMAL_STATUS_SEVERE -> "severe"
                        PowerManager.THERMAL_STATUS_CRITICAL -> "critical"
                        PowerManager.THERMAL_STATUS_EMERGENCY -> "emergency"
                        PowerManager.THERMAL_STATUS_SHUTDOWN -> "shutdown"
                        else -> "unknown"
                    }
                } else null
                result.success(
                    mapOf(
                        "totalRamBytes" to memory.totalMem,
                        "availableRamBytes" to memory.availMem,
                        "cpuArchitecture" to Build.SUPPORTED_ABIS.joinToString(","),
                        "cpuCores" to Runtime.getRuntime().availableProcessors(),
                        "availableStorageBytes" to stat.availableBytes,
                        "thermalState" to thermal,
                        "batteryLevel" to batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY),
                        // Android does not expose a dependable cross-device accelerator probe.
                        "hasGpuAcceleration" to null,
                    )
                )
            } catch (e: Exception) {
                result.error("DEVICE_PROFILE_ERROR", e.localizedMessage, null)
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ocrChannel).setMethodCallHandler { call, result ->
            if (call.method != "recognizeText") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val imagePath = call.argument<String>("path")
            if (imagePath.isNullOrBlank()) {
                result.error("OCR_INPUT_ERROR", "An image path is required", null)
                return@setMethodCallHandler
            }
            try {
                val image = InputImage.fromFilePath(this, android.net.Uri.fromFile(java.io.File(imagePath)))
                val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                recognizer.process(image)
                    .addOnSuccessListener { recognized ->
                        result.success(mapOf("text" to recognized.text, "confidence" to null))
                        recognizer.close()
                    }
                    .addOnFailureListener { error ->
                        result.error("OCR_PROCESSING_ERROR", error.localizedMessage, null)
                        recognizer.close()
                    }
            } catch (error: Exception) {
                result.error("OCR_INPUT_ERROR", error.localizedMessage, null)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val share = shareHandler.parse(intent) ?: return
        setIntent(Intent())
        val channel = shareMethodChannel
        if (channel != null) {
            channel.invokeMethod("onShare", share)
        } else {
            pendingShare = share
        }
    }
}
