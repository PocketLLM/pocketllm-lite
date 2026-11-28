package com.pocketllm.pocketllm_lite

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Handles Android in-app APK update permission checks, unknown-app-sources
 * deep-links, and system PackageInstaller launches via FileProvider.
 */
class ApkInstallerHandler(
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {

    private var pendingInstallResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls())
            "openUnknownAppSourcesSettings" -> openUnknownAppSourcesSettings(result)
            "installApk" -> installApk(call, result)
            else -> result.notImplemented()
        }
    }

    private fun canRequestPackageInstalls(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return activity.packageManager.canRequestPackageInstalls()
    }

    private fun openUnknownAppSourcesSettings(result: MethodChannel.Result) {
        val packageUri = Uri.parse("package:${activity.packageName}")
        val intents = listOf(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, packageUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
            },
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri),
        )
        for (intent in intents) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                if (intent.resolveActivity(activity.packageManager) != null) {
                    activity.startActivity(intent)
                    result.success(true)
                    return
                }
            } catch (_: Exception) {
                // Fall back to App Info page if vendor Settings rejects deep link.
            }
        }
        result.success(false)
    }

    private fun installApk(call: MethodCall, result: MethodChannel.Result) {
        val rawPath = call.argument<String>("path")
        if (rawPath.isNullOrBlank()) {
            result.error("INVALID_APK_PATH", "APK path is required.", null)
            return
        }

        val apkFile = try {
            File(rawPath).canonicalFile
        } catch (e: Exception) {
            result.error("INVALID_APK_PATH", "Could not resolve APK path: ${e.localizedMessage}", null)
            return
        }

        val filesRoot = activity.filesDir.canonicalFile.path + File.separator
        val cacheRoot = activity.cacheDir.canonicalFile.path + File.separator
        val isAllowedLocation =
            apkFile.path.startsWith(filesRoot) || apkFile.path.startsWith(cacheRoot)
        if (!isAllowedLocation || !apkFile.exists() || !apkFile.isFile || apkFile.length() <= 0L) {
            result.error("INVALID_APK_PATH", "Verified APK file not found inside app storage.", null)
            return
        }

        if (!canRequestPackageInstalls()) {
            result.success(mapOf("status" to "permission_required"))
            return
        }

        try {
            val authority = "${activity.packageName}.fileProvider"
            val apkUri = FileProvider.getUriForFile(activity, authority, apkFile)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                putExtra(Intent.EXTRA_RETURN_RESULT, true)
            }

            if (installIntent.resolveActivity(activity.packageManager) == null) {
                result.error(
                    "NO_INSTALLER",
                    "No Android package installer is available on this device.",
                    null,
                )
                return
            }

            pendingInstallResult?.success(mapOf("status" to "canceled"))
            pendingInstallResult = result
            activity.startActivityForResult(installIntent, REQUEST_CODE_INSTALL_APK)
        } catch (e: Exception) {
            pendingInstallResult = null
            result.error("INSTALL_LAUNCH_FAILED", e.localizedMessage ?: e.toString(), null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_INSTALL_APK) return false
        val callback = pendingInstallResult ?: return true
        pendingInstallResult = null

        when (resultCode) {
            Activity.RESULT_OK -> callback.success(mapOf("status" to "installed"))
            Activity.RESULT_CANCELED -> callback.success(mapOf("status" to "canceled"))
            else -> {
                val code = data?.getIntExtra("android.intent.extra.INSTALL_RESULT", -1) ?: -1
                callback.success(
                    mapOf(
                        "status" to "failed",
                        "code" to code,
                        "message" to "Android installer rejected the update (code $code). " +
                            "If upgrading between debug and release builds, uninstall the old build first.",
                    ),
                )
            }
        }
        return true
    }

    companion object {
        const val REQUEST_CODE_INSTALL_APK = 7409
    }
}
