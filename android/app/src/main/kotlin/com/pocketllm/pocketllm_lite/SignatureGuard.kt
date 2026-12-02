package com.pocketllm.pocketllm_lite

import android.app.Activity
import android.app.AlertDialog
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

/**
 * Blocks copies of an official build that were modified and signed again.
 * Only builds made with `-Prelease.requireSigning=true` enforce it, so forks and
 * local builds are unaffected. Unlocked bootloaders and root are not checked.
 */
object SignatureGuard {
    private const val PLAY_STORE = "com.android.vending"

    /** Public SHA-256 certificate fingerprints. */
    private val trusted = setOf(
        // GitHub releases; also the Play upload key.
        "c8e8e12198bcb2a46ddfeac5335fc6e33422d0c0e8c41f80de1d49e3f08f8064",
        // Google Play app signing keys (Play Console > App signing).
        "9bab5cc63610bc40d0971ea8053e9a31f6c09f6b3f822c259ba003825cf5ab4a",
        "a41a11caba03ce0ca94353fe64d2714973406270cf0f8b878bd0fd007f6f18f1",
        "b905df4a10364a7f53c1f4bdc12b76b4416be9ce08688ab8889ba2442a94069b",
    )

    fun isTrusted(context: Context): Boolean =
        try {
            // Android sets the installer name itself, so a re-signed copy
            // cannot claim it came from Play.
            installer(context) == PLAY_STORE ||
                certificates(context).any { it in trusted }
        } catch (_: Exception) {
            false
        }

    fun block(activity: Activity) {
        AlertDialog.Builder(activity, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle(R.string.modified_copy_title)
            .setMessage(R.string.modified_copy_message)
            .setCancelable(false)
            .setPositiveButton(android.R.string.ok) { _, _ -> activity.finishAndRemoveTask() }
            .show()
    }

    private fun installer(context: Context): String? {
        val manager = context.packageManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            manager.getInstallSourceInfo(context.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            manager.getInstallerPackageName(context.packageName)
        }
    }

    private fun certificates(context: Context): List<String> {
        val manager = context.packageManager
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = manager.getPackageInfo(
                context.packageName,
                PackageManager.GET_SIGNING_CERTIFICATES,
            ).signingInfo ?: return emptyList()
            if (info.hasMultipleSigners()) info.apkContentsSigners else info.signingCertificateHistory
        } else {
            @Suppress("DEPRECATION")
            manager.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES).signatures
        } ?: return emptyList()
        val digest = MessageDigest.getInstance("SHA-256")
        return signatures.map { signature ->
            digest.digest(signature.toByteArray()).joinToString("") { "%02x".format(it) }
        }
    }
}
