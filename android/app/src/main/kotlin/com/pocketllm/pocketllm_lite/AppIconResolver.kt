package com.pocketllm.pocketllm_lite

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.Telephony
import java.io.ByteArrayOutputStream
import java.util.concurrent.ConcurrentHashMap

/**
 * Resolves the user's real installed apps for each local connector category
 * and safely rasterizes AdaptiveIconDrawable / VectorDrawable icons into PNG bytes.
 */
class AppIconResolver(private val context: Context) {
    private val iconCache = ConcurrentHashMap<String, ByteArray>()
    private val pm: PackageManager = context.packageManager

    fun resolveAppMetadata(connectorId: String): Map<String, Any?> {
        val pkg = resolvePackageName(connectorId) ?: return mapOf(
            "connectorId" to connectorId,
            "installed" to false,
            "packageName" to null,
            "appName" to null,
            "iconPng" to null,
        )
        return resolvePackageMetadata(pkg, connectorId = connectorId)
    }

    fun resolvePackageMetadata(
        packageName: String,
        connectorId: String? = null,
    ): Map<String, Any?> {
        return try {
            val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            val label = pm.getApplicationLabel(appInfo).toString()
            val iconBytes = iconCache.getOrPut(packageName) {
                drawableToPngBytes(pm.getApplicationIcon(appInfo), sizePx = 96)
            }
            mapOf(
                if (connectorId != null) "connectorId" to connectorId else "connectorId" to null,
                "installed" to true,
                "packageName" to packageName,
                "appName" to label,
                "iconPng" to iconBytes,
            )
        } catch (_: Exception) {
            mapOf(
                "connectorId" to connectorId,
                "installed" to false,
                "packageName" to packageName,
                "appName" to null,
                "iconPng" to null,
            )
        }
    }

    private fun resolvePackageName(connectorId: String): String? {
        return when (connectorId) {
            "sms" -> Telephony.Sms.getDefaultSmsPackage(context)
                ?: resolveIntentPackage(Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:")))
            "calendar" -> resolveIntentPackage(
                Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI),
            ) ?: resolveIntentPackage(
                Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, Intent.CATEGORY_APP_CALENDAR),
            )
            "clock" -> resolveIntentPackage(Intent(AlarmClock.ACTION_SET_ALARM))
                ?: resolveIntentPackage(Intent(AlarmClock.ACTION_SET_TIMER))
            "email" -> resolveIntentPackage(Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")))
            "contacts" -> resolveIntentPackage(
                Intent(Intent.ACTION_PICK).setType("vnd.android.cursor.dir/contact"),
            )
            "maps" -> resolveIntentPackage(
                Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=cafe")),
            )
            "phone" -> resolveIntentPackage(
                Intent(Intent.ACTION_DIAL, Uri.parse("tel:123")),
            )
            else -> null
        }
    }

    private fun resolveIntentPackage(intent: Intent): String? {
        val flags = PackageManager.MATCH_DEFAULT_ONLY
        val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.resolveActivity(intent, PackageManager.ResolveInfoFlags.of(flags.toLong()))
        } else {
            @Suppress("DEPRECATION")
            pm.resolveActivity(intent, flags)
        }
        val pkg = resolved?.activityInfo?.packageName
        // Avoid returning Android's generic system resolver/chooser ("android").
        if (pkg != null && pkg != "android" && pkg != "com.android.intentresolver") {
            return pkg
        }

        val list = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(flags.toLong()))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, flags)
        }
        return list.firstOrNull {
            val p = it.activityInfo?.packageName
            p != null && p != "android" && p != "com.android.intentresolver"
        }?.activityInfo?.packageName
    }

    private fun drawableToPngBytes(drawable: Drawable, sizePx: Int): ByteArray {
        val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 95, out)
        bitmap.recycle()
        return out.toByteArray()
    }
}
