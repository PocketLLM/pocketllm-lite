package com.pocketllm.pocketllm_lite

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.StatFs
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Zero-permission live device telemetry collector for ephemeral per-turn
 * runtime context injection and the on-demand device_telemetry tool.
 */
class DeviceTelemetryCollector(private val context: Context) {
    fun collect(): Map<String, Any?> {
        val now = Date()
        val tz = TimeZone.getDefault()
        val isoDate = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
        val weekday = SimpleDateFormat("EEEE", Locale.US).format(now)
        val time24 = SimpleDateFormat("HH:mm:ss", Locale.US).format(now)
        val offset = SimpleDateFormat("XXX", Locale.US).format(now)

        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        am.getMemoryInfo(memInfo)

        val stat = StatFs(Environment.getDataDirectory().path)

        val batIntent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val batteryPct = if (level >= 0 && scale > 0) (level * 100) / scale else -1
        val status = batIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        val tempC = (batIntent?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0) / 10.0

        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val thermal = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            when (pm.currentThermalStatus) {
                PowerManager.THERMAL_STATUS_NONE -> "NONE"
                PowerManager.THERMAL_STATUS_LIGHT -> "LIGHT"
                PowerManager.THERMAL_STATUS_MODERATE -> "MODERATE"
                PowerManager.THERMAL_STATUS_SEVERE -> "SEVERE"
                PowerManager.THERMAL_STATUS_CRITICAL -> "CRITICAL"
                PowerManager.THERMAL_STATUS_EMERGENCY -> "EMERGENCY"
                PowerManager.THERMAL_STATUS_SHUTDOWN -> "SHUTDOWN"
                else -> "UNKNOWN"
            }
        } else {
            "UNSUPPORTED"
        }

        val netType = try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val caps = cm.getNetworkCapabilities(cm.activeNetwork)
            when {
                caps == null -> "none"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
                else -> "other"
            }
        } catch (_: SecurityException) {
            "unknown"
        }

        return mapOf(
            "isoDate" to isoDate,
            "weekday" to weekday,
            "time24" to time24,
            "timezoneName" to tz.id,
            "utcOffset" to offset,
            "epochMs" to now.time,
            "deviceModel" to "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
            "androidVersion" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "primaryAbi" to (Build.SUPPORTED_ABIS.firstOrNull() ?: "unknown"),
            "ramAvailBytes" to memInfo.availMem,
            "ramTotalBytes" to memInfo.totalMem,
            "lowMemory" to memInfo.lowMemory,
            "storageAvailBytes" to stat.availableBytes,
            "storageTotalBytes" to stat.totalBytes,
            "batteryPct" to batteryPct,
            "isCharging" to isCharging,
            "batteryTempC" to tempC,
            "powerSaveMode" to pm.isPowerSaveMode,
            "thermalStatus" to thermal,
            "networkTransport" to netType,
        )
    }
}
