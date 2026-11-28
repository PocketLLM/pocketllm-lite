package com.pocketllm.pocketllm_lite

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.content.ActivityNotFoundException
import android.content.ClipboardManager
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.Settings
import android.provider.Telephony
import android.telephony.SmsManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone
import java.util.concurrent.Executors

/**
 * Handles local app connectors, runtime permission queries/requests,
 * app icon resolution, and device telemetry off the Android main thread.
 */
class LocalAppConnectorHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val iconResolver = AppIconResolver(activity)
    private val telemetryCollector = DeviceTelemetryCollector(activity)

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var requestedPermissions: List<String> = emptyList()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getTelemetry" -> runAsync(result) {
                telemetryCollector.collect()
            }
            "resolveApps" -> {
                val ids = call.argument<List<String>>("connectorIds")
                    ?: listOf("calendar", "sms", "clock", "contacts", "email", "maps", "phone")
                runAsync(result) {
                    val statuses = permissionStatusesMap()
                    val out = mutableMapOf<String, Map<String, Any?>>()
                    for (id in ids) {
                        val meta = iconResolver.resolveAppMetadata(id).toMutableMap()
                        meta.putAll(connectorPermissionFields(id, statuses))
                        out[id] = meta
                    }
                    out
                }
            }
            "resolvePackageIcon" -> {
                val pkg = call.argument<String>("packageName")
                if (pkg.isNullOrBlank()) {
                    result.error("INVALID_ARGS", "packageName is required", null)
                    return
                }
                runAsync(result) {
                    iconResolver.resolvePackageMetadata(pkg)
                }
            }
            "getPermissionStatuses" -> runAsync(result) {
                permissionStatusesMap()
            }
            "requestPermissions" -> {
                val perms = call.argument<List<String>>("permissions") ?: emptyList()
                if (perms.isEmpty()) {
                    result.success(permissionStatusesMap())
                    return
                }
                if (pendingPermissionResult != null) {
                    result.error("PERMISSION_IN_PROGRESS", "A permission request is already active.", null)
                    return
                }
                val alreadyAll = perms.all { hasPermission(it) }
                if (alreadyAll) {
                    result.success(permissionStatusesMap())
                    return
                }
                pendingPermissionResult = result
                requestedPermissions = perms
                ActivityCompat.requestPermissions(activity, perms.toTypedArray(), REQUEST_CODE_PERMS)
            }
            "openAppSettings" -> {
                try {
                    val intent = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    activity.startActivity(intent)
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                } catch (e: Exception) {
                    result.error("SETTINGS_OPEN_ERROR", e.localizedMessage, null)
                }
            }
            "clipboardRead" -> {
                if (!activity.hasWindowFocus()) {
                    result.success(mapOf("available" to false, "reason" to "App is not in foreground."))
                    return
                }
                try {
                    val cm = activity.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    val clip = cm.primaryClip
                    val text = if (clip != null && clip.itemCount > 0) {
                        clip.getItemAt(0).coerceToText(activity)?.toString()
                    } else {
                        null
                    }
                    result.success(mapOf("available" to !text.isNullOrEmpty(), "text" to (text ?: "")))
                } catch (e: Exception) {
                    result.error("CLIPBOARD_ERROR", e.localizedMessage, null)
                }
            }
            "calendarListEvents" -> {
                val now = System.currentTimeMillis()
                val startMs = call.argument<Number>("startMs")?.toLong() ?: now
                val endMs = call.argument<Number>("endMs")?.toLong() ?: (startMs + 7L * 24 * 60 * 60 * 1000)
                val limit = (call.argument<Int>("limit") ?: 15).coerceIn(1, 20)
                runAsync(result) {
                    if (!hasPermission(Manifest.permission.READ_CALENDAR)) {
                        throw SecurityException("READ_CALENDAR permission is not granted.")
                    }
                    queryCalendarInstances(startMs, endMs, limit)
                }
            }
            "calendarCreateEvent" -> {
                val title = call.argument<String>("title")?.trim().orEmpty()
                val startMs = call.argument<Number>("startMs")?.toLong()
                val endMs = call.argument<Number>("endMs")?.toLong()
                val location = call.argument<String>("location")?.trim().orEmpty()
                val description = call.argument<String>("description")?.trim().orEmpty()
                if (title.isEmpty() || startMs == null || endMs == null) {
                    result.error("INVALID_ARGS", "title, startMs, and endMs are required.", null)
                    return
                }
                runAsync(result) {
                    if (!hasPermission(Manifest.permission.WRITE_CALENDAR) ||
                        !hasPermission(Manifest.permission.READ_CALENDAR)
                    ) {
                        throw SecurityException("WRITE_CALENDAR permission is not granted.")
                    }
                    insertCalendarEvent(title, startMs, endMs, location, description)
                }
            }
            "calendarDraftEvent" -> {
                val title = call.argument<String>("title")?.trim().orEmpty()
                val startMs = call.argument<Number>("startMs")?.toLong()
                val endMs = call.argument<Number>("endMs")?.toLong()
                val location = call.argument<String>("location")?.trim().orEmpty()
                val intent = Intent(Intent.ACTION_INSERT)
                    .setData(CalendarContract.Events.CONTENT_URI)
                    .putExtra(CalendarContract.Events.TITLE, title)
                    .putExtra(CalendarContract.Events.EVENT_LOCATION, location)
                if (startMs != null) intent.putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startMs)
                if (endMs != null) intent.putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endMs)
                launchExternalIntent(intent, result)
            }
            "contactsSearch" -> {
                val query = call.argument<String>("query")?.trim().orEmpty()
                if (query.isEmpty()) {
                    result.success(emptyList<Map<String, Any?>>())
                    return
                }
                runAsync(result) {
                    if (!hasPermission(Manifest.permission.READ_CONTACTS)) {
                        throw SecurityException("READ_CONTACTS permission is not granted.")
                    }
                    searchContacts(query)
                }
            }
            "smsDraft" -> {
                val number = call.argument<String>("number")?.trim().orEmpty()
                val body = call.argument<String>("body")?.trim().orEmpty()
                val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(number)}"))
                    .putExtra("sms_body", body)
                launchExternalIntent(intent, result)
            }
            "smsReadRecent" -> {
                val limit = (call.argument<Int>("limit") ?: 5).coerceIn(1, 5)
                runAsync(result) {
                    if (!hasPermission(Manifest.permission.READ_SMS)) {
                        throw SecurityException("READ_SMS permission is not granted.")
                    }
                    readRecentSms(limit)
                }
            }
            "smsSendDirect" -> {
                val number = call.argument<String>("number")?.trim().orEmpty()
                val body = call.argument<String>("body")?.trim().orEmpty()
                if (number.isEmpty() || body.isEmpty()) {
                    result.error("INVALID_ARGS", "number and body are required.", null)
                    return
                }
                runAsync(result) {
                    if (!hasPermission(Manifest.permission.SEND_SMS)) {
                        throw SecurityException("SEND_SMS permission is not granted.")
                    }
                    sendDirectSms(number, body)
                }
            }
            "clockSetAlarm" -> {
                val hour = call.argument<Int>("hour") ?: 0
                val minute = call.argument<Int>("minute") ?: 0
                val label = call.argument<String>("label") ?: ""
                val days = call.argument<List<Int>>("days")
                val intent = Intent(AlarmClock.ACTION_SET_ALARM)
                    .putExtra(AlarmClock.EXTRA_HOUR, hour)
                    .putExtra(AlarmClock.EXTRA_MINUTES, minute)
                    .putExtra(AlarmClock.EXTRA_MESSAGE, label)
                    .putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                if (!days.isNullOrEmpty()) {
                    intent.putIntegerArrayListExtra(AlarmClock.EXTRA_DAYS, ArrayList(days))
                }
                launchExternalIntent(intent, result)
            }
            "clockSetTimer" -> {
                val seconds = call.argument<Int>("seconds") ?: 0
                val label = call.argument<String>("label") ?: ""
                val intent = Intent(AlarmClock.ACTION_SET_TIMER)
                    .putExtra(AlarmClock.EXTRA_LENGTH, seconds)
                    .putExtra(AlarmClock.EXTRA_MESSAGE, label)
                    .putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                launchExternalIntent(intent, result)
            }
            else -> result.notImplemented()
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE_PERMS) return false
        val pending = pendingPermissionResult ?: return false
        pendingPermissionResult = null
        val requested = requestedPermissions
        requestedPermissions = emptyList()
        runAsync(pending) {
            val map = permissionStatusesMap().toMutableMap()
            val deniedWithNoRationale = requested.any { perm ->
                !hasPermission(perm) && !ActivityCompat.shouldShowRequestPermissionRationale(activity, perm)
            }
            map["restrictedLikely"] = isSideloaded() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && deniedWithNoRationale
            map
        }
        return true
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (sec: SecurityException) {
                mainHandler.post {
                    result.error("PERMISSION_DENIED", sec.localizedMessage ?: "Permission denied", null)
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("CONNECTOR_ERROR", e.localizedMessage ?: e.javaClass.simpleName, null)
                }
            }
        }
    }

    private fun launchExternalIntent(intent: Intent, result: MethodChannel.Result) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            if (intent.resolveActivity(activity.packageManager) == null) {
                result.success(false)
            } else {
                activity.startActivity(intent)
                result.success(true)
            }
        } catch (_: ActivityNotFoundException) {
            result.success(false)
        } catch (e: Exception) {
            result.error("INTENT_ERROR", e.localizedMessage, null)
        }
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(activity, permission) == PackageManager.PERMISSION_GRANTED
    }

    private fun isSideloaded(): Boolean {
        return try {
            val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                activity.packageManager.getInstallSourceInfo(activity.packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                activity.packageManager.getInstallerPackageName(activity.packageName)
            }
            installer != "com.android.vending"
        } catch (_: Exception) {
            false
        }
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = activity.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    private fun permissionStatusesMap(): Map<String, Any?> {
        val notifGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            hasPermission(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            true
        }
        return mapOf(
            "READ_CALENDAR" to hasPermission(Manifest.permission.READ_CALENDAR),
            "WRITE_CALENDAR" to hasPermission(Manifest.permission.WRITE_CALENDAR),
            "READ_CONTACTS" to hasPermission(Manifest.permission.READ_CONTACTS),
            "READ_SMS" to hasPermission(Manifest.permission.READ_SMS),
            "SEND_SMS" to hasPermission(Manifest.permission.SEND_SMS),
            "POST_NOTIFICATIONS" to notifGranted,
            "canScheduleExactAlarms" to canScheduleExactAlarms(),
            "isSideloaded" to isSideloaded(),
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    private fun connectorPermissionFields(
        connectorId: String,
        statuses: Map<String, Any?>,
    ): Map<String, Any?> {
        val sideloaded = statuses["isSideloaded"] == true
        val sdkInt = statuses["sdkInt"] as? Int ?: Build.VERSION.SDK_INT
        val readCal = statuses["READ_CALENDAR"] == true
        val writeCal = statuses["WRITE_CALENDAR"] == true
        val readContacts = statuses["READ_CONTACTS"] == true
        val readSms = statuses["READ_SMS"] == true
        val sendSms = statuses["SEND_SMS"] == true
        val notif = statuses["POST_NOTIFICATIONS"] == true

        val (readOk, writeOk, restrictedLikely) = when (connectorId) {
            "calendar" -> Triple(readCal, writeCal, false)
            "contacts" -> Triple(readContacts, false, false)
            "sms" -> {
                val restricted = sideloaded && sdkInt >= Build.VERSION_CODES.TIRAMISU && !readSms && !sendSms
                Triple(readSms, sendSms, restricted)
            }
            "clock" -> Triple(true, true, false)
            "email", "maps", "phone" -> Triple(false, true, false)
            "notifications" -> Triple(notif, notif, false)
            else -> Triple(false, false, false)
        }
        return mapOf(
            "readGranted" to readOk,
            "writeGranted" to writeOk,
            "restrictedLikely" to restrictedLikely,
            "isSideloaded" to sideloaded,
            "sdkInt" to sdkInt,
        )
    }

    private fun queryCalendarInstances(
        startMs: Long,
        endMs: Long,
        limit: Int,
    ): List<Map<String, Any?>> {
        val builder = CalendarContract.Instances.CONTENT_URI.buildUpon()
        ContentUris.appendId(builder, startMs)
        ContentUris.appendId(builder, endMs)
        val projection = arrayOf(
            CalendarContract.Instances.EVENT_ID,
            CalendarContract.Instances.TITLE,
            CalendarContract.Instances.BEGIN,
            CalendarContract.Instances.END,
            CalendarContract.Instances.EVENT_LOCATION,
            CalendarContract.Instances.ALL_DAY,
        )
        val events = mutableListOf<Map<String, Any?>>()
        activity.contentResolver.query(
            builder.build(),
            projection,
            null,
            null,
            "${CalendarContract.Instances.BEGIN} ASC",
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(CalendarContract.Instances.EVENT_ID)
            val titleIdx = cursor.getColumnIndex(CalendarContract.Instances.TITLE)
            val beginIdx = cursor.getColumnIndex(CalendarContract.Instances.BEGIN)
            val endIdx = cursor.getColumnIndex(CalendarContract.Instances.END)
            val locIdx = cursor.getColumnIndex(CalendarContract.Instances.EVENT_LOCATION)
            val allDayIdx = cursor.getColumnIndex(CalendarContract.Instances.ALL_DAY)
            while (cursor.moveToNext() && events.size < limit) {
                events.add(
                    mapOf(
                        "eventId" to if (idIdx >= 0) cursor.getLong(idIdx) else null,
                        "title" to (if (titleIdx >= 0) cursor.getString(titleIdx) else null).orEmpty(),
                        "startMs" to if (beginIdx >= 0) cursor.getLong(beginIdx) else 0L,
                        "endMs" to if (endIdx >= 0) cursor.getLong(endIdx) else 0L,
                        "location" to (if (locIdx >= 0) cursor.getString(locIdx) else null).orEmpty(),
                        "allDay" to (if (allDayIdx >= 0) cursor.getInt(allDayIdx) == 1 else false),
                    ),
                )
            }
        }
        return events
    }

    private fun insertCalendarEvent(
        title: String,
        startMs: Long,
        endMs: Long,
        location: String,
        description: String,
    ): Map<String, Any?> {
        val calId = findPrimaryWritableCalendarId()
            ?: throw IllegalStateException("No writable calendar account found on this device.")
        val values = ContentValues().apply {
            put(CalendarContract.Events.CALENDAR_ID, calId)
            put(CalendarContract.Events.TITLE, title)
            put(CalendarContract.Events.DTSTART, startMs)
            put(CalendarContract.Events.DTEND, endMs)
            put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
            if (location.isNotEmpty()) put(CalendarContract.Events.EVENT_LOCATION, location)
            if (description.isNotEmpty()) put(CalendarContract.Events.DESCRIPTION, description)
        }
        val uri = activity.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            ?: throw IllegalStateException("Calendar provider rejected event insertion.")
        val eventId = uri.lastPathSegment?.toLongOrNull()
        return mapOf(
            "created" to true,
            "eventId" to eventId,
            "calendarId" to calId,
            "title" to title,
            "startMs" to startMs,
            "endMs" to endMs,
            "location" to location,
        )
    }

    private fun findPrimaryWritableCalendarId(): Long? {
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.IS_PRIMARY,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
        )
        val selection = "${CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL} >= ?"
        val selectionArgs = arrayOf(CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR.toString())
        var fallbackId: Long? = null
        activity.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            selection,
            selectionArgs,
            null,
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(CalendarContract.Calendars._ID)
            val primaryIdx = cursor.getColumnIndex(CalendarContract.Calendars.IS_PRIMARY)
            while (cursor.moveToNext()) {
                if (idIdx < 0) continue
                val id = cursor.getLong(idIdx)
                if (fallbackId == null) fallbackId = id
                if (primaryIdx >= 0 && cursor.getInt(primaryIdx) == 1) {
                    return id
                }
            }
        }
        return fallbackId
    }

    private fun searchContacts(query: String): List<Map<String, Any?>> {
        val byName = linkedMapOf<String, MutableMap<String, Any?>>()
        val phoneLike = "%$query%"

        activity.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
            ),
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ? OR ${ContactsContract.CommonDataKinds.Phone.NUMBER} LIKE ?",
            arrayOf(phoneLike, phoneLike),
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} ASC",
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Phone.CONTACT_ID)
            val nameIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
            val numIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
            while (cursor.moveToNext() && byName.size < 5) {
                val id = if (idIdx >= 0) cursor.getString(idIdx) else continue
                val name = (if (nameIdx >= 0) cursor.getString(nameIdx) else null).orEmpty()
                val num = (if (numIdx >= 0) cursor.getString(numIdx) else null).orEmpty()
                val entry = byName.getOrPut(id) {
                    mutableMapOf("name" to name, "phones" to mutableListOf<String>(), "emails" to mutableListOf<String>())
                }
                @Suppress("UNCHECKED_CAST")
                val phones = entry["phones"] as MutableList<String>
                if (num.isNotEmpty() && !phones.contains(num)) phones.add(num)
            }
        }

        activity.contentResolver.query(
            ContactsContract.CommonDataKinds.Email.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Email.CONTACT_ID,
                ContactsContract.CommonDataKinds.Email.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Email.ADDRESS,
            ),
            "${ContactsContract.CommonDataKinds.Email.DISPLAY_NAME} LIKE ? OR ${ContactsContract.CommonDataKinds.Email.ADDRESS} LIKE ?",
            arrayOf(phoneLike, phoneLike),
            "${ContactsContract.CommonDataKinds.Email.DISPLAY_NAME} ASC",
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Email.CONTACT_ID)
            val nameIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Email.DISPLAY_NAME)
            val addrIdx = cursor.getColumnIndex(ContactsContract.CommonDataKinds.Email.ADDRESS)
            while (cursor.moveToNext() && (byName.size < 5 || byName.containsKey(if (idIdx >= 0) cursor.getString(idIdx) else ""))) {
                val id = if (idIdx >= 0) cursor.getString(idIdx) else continue
                val name = (if (nameIdx >= 0) cursor.getString(nameIdx) else null).orEmpty()
                val addr = (if (addrIdx >= 0) cursor.getString(addrIdx) else null).orEmpty()
                if (byName.size >= 5 && !byName.containsKey(id)) continue
                val entry = byName.getOrPut(id) {
                    mutableMapOf("name" to name, "phones" to mutableListOf<String>(), "emails" to mutableListOf<String>())
                }
                @Suppress("UNCHECKED_CAST")
                val emails = entry["emails"] as MutableList<String>
                if (addr.isNotEmpty() && !emails.contains(addr)) emails.add(addr)
            }
        }

        return byName.values.take(5).toList()
    }

    private fun readRecentSms(limit: Int): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        activity.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(
                Telephony.Sms.ADDRESS,
                Telephony.Sms.BODY,
                Telephony.Sms.DATE,
            ),
            null,
            null,
            "${Telephony.Sms.DATE} DESC",
        )?.use { cursor ->
            val addrIdx = cursor.getColumnIndex(Telephony.Sms.ADDRESS)
            val bodyIdx = cursor.getColumnIndex(Telephony.Sms.BODY)
            val dateIdx = cursor.getColumnIndex(Telephony.Sms.DATE)
            while (cursor.moveToNext() && messages.size < limit) {
                val body = (if (bodyIdx >= 0) cursor.getString(bodyIdx) else null).orEmpty()
                messages.add(
                    mapOf(
                        "sender" to (if (addrIdx >= 0) cursor.getString(addrIdx) else null).orEmpty(),
                        "body" to if (body.length > 240) "${body.take(240)}..." else body,
                        "timestampMs" to if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L,
                    ),
                )
            }
        }
        return messages
    }

    private fun sendDirectSms(number: String, body: String): Map<String, Any?> {
        val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            activity.getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }
        val parts = smsManager.divideMessage(body)
        if (parts.size > 1) {
            smsManager.sendMultipartTextMessage(number, null, parts, null, null)
        } else {
            smsManager.sendTextMessage(number, null, body, null, null)
        }
        return mapOf("sent" to true, "recipient" to number, "parts" to parts.size)
    }

    companion object {
        private const val REQUEST_CODE_PERMS = 4812
    }
}
