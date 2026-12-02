package com.pocketllm.pocketllm_lite

import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.common.model.RemoteModelManager
import com.google.mlkit.nl.languageid.LanguageIdentification
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.TranslateRemoteModel
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.TranslatorOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * On-device ML Kit offline translation & language identification bridge.
 *
 * Pack downloads are ONLY triggered via the explicit `downloadModel` call
 * (which Dart gates behind Strict Offline and user confirmation). Calling
 * `translate` never silently downloads a pack over the network.
 */
class OfflineTranslatorHandler : MethodChannel.MethodCallHandler {
    private val modelManager = RemoteModelManager.getInstance()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "identifyLanguage" -> handleIdentify(call, result)
            "listDownloadedModels" -> handleListDownloaded(result)
            "downloadModel" -> handleDownload(call, result)
            "deleteModel" -> handleDelete(call, result)
            "translate" -> handleTranslate(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleIdentify(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text")?.trim() ?: ""
        if (text.isEmpty()) {
            result.success(null)
            return
        }
        val identifier = LanguageIdentification.getClient()
        identifier.identifyLanguage(text)
            .addOnSuccessListener { code ->
                identifier.close()
                result.success(if (code == "und") null else code)
            }
            .addOnFailureListener { error ->
                identifier.close()
                result.error("LANG_ID_ERROR", error.localizedMessage, null)
            }
    }

    private fun handleListDownloaded(result: MethodChannel.Result) {
        modelManager.getDownloadedModels(TranslateRemoteModel::class.java)
            .addOnSuccessListener { models ->
                val codes = models.map { it.language }.sorted()
                result.success(codes)
            }
            .addOnFailureListener { error ->
                result.error("LIST_MODELS_ERROR", error.localizedMessage, null)
            }
    }

    private fun handleDownload(call: MethodCall, result: MethodChannel.Result) {
        val rawCode = call.argument<String>("language") ?: ""
        val lang = TranslateLanguage.fromLanguageTag(rawCode)
        if (lang == null) {
            result.error("UNSUPPORTED_LANGUAGE", "Unsupported language code: $rawCode", null)
            return
        }
        val wifiOnly = call.argument<Boolean>("wifiOnly") ?: false
        val model = TranslateRemoteModel.Builder(lang).build()
        val conditionsBuilder = DownloadConditions.Builder()
        if (wifiOnly) {
            conditionsBuilder.requireWifi()
        }
        modelManager.download(model, conditionsBuilder.build())
            .addOnSuccessListener { result.success(true) }
            .addOnFailureListener { error ->
                result.error("DOWNLOAD_ERROR", error.localizedMessage, null)
            }
    }

    private fun handleDelete(call: MethodCall, result: MethodChannel.Result) {
        val rawCode = call.argument<String>("language") ?: ""
        val lang = TranslateLanguage.fromLanguageTag(rawCode)
        if (lang == null) {
            result.error("UNSUPPORTED_LANGUAGE", "Unsupported language code: $rawCode", null)
            return
        }
        val model = TranslateRemoteModel.Builder(lang).build()
        modelManager.deleteDownloadedModel(model)
            .addOnSuccessListener { result.success(true) }
            .addOnFailureListener { error ->
                result.error("DELETE_ERROR", error.localizedMessage, null)
            }
    }

    private fun handleTranslate(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text") ?: ""
        val rawSource = call.argument<String>("source") ?: ""
        val rawTarget = call.argument<String>("target") ?: ""
        val source = TranslateLanguage.fromLanguageTag(rawSource)
        val target = TranslateLanguage.fromLanguageTag(rawTarget)
        if (source == null || target == null) {
            result.error(
                "UNSUPPORTED_LANGUAGE",
                "Unsupported language pair: $rawSource -> $rawTarget",
                null,
            )
            return
        }
        if (text.trim().isEmpty()) {
            result.success("")
            return
        }
        if (source == target) {
            result.success(text)
            return
        }

        // Verify both offline packs are already installed so translate() never
        // performs an unexpected network fetch.
        modelManager.getDownloadedModels(TranslateRemoteModel::class.java)
            .addOnSuccessListener { downloaded ->
                val codes = downloaded.map { it.language }.toSet()
                val missing = mutableListOf<String>()
                if (!codes.contains(source)) missing.add(source)
                if (!codes.contains(target)) missing.add(target)
                if (missing.isNotEmpty()) {
                    result.error(
                        "PACK_MISSING",
                        "Missing offline translation packs: ${missing.joinToString(",")}",
                        missing,
                    )
                    return@addOnSuccessListener
                }
                val options = TranslatorOptions.Builder()
                    .setSourceLanguage(source)
                    .setTargetLanguage(target)
                    .build()
                val translator = Translation.getClient(options)
                translator.translate(text)
                    .addOnSuccessListener { translated ->
                        translator.close()
                        result.success(translated)
                    }
                    .addOnFailureListener { error ->
                        translator.close()
                        result.error("TRANSLATE_ERROR", error.localizedMessage, null)
                    }
            }
            .addOnFailureListener { error ->
                result.error("TRANSLATE_ERROR", error.localizedMessage, null)
            }
    }
}
