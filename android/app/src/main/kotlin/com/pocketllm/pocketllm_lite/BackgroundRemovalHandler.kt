package com.pocketllm.pocketllm_lite

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation
import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

/**
 * On-device foreground subject segmentation (background removal) backed by
 * Google ML Kit Subject Segmentation. Outputs a transparent-background PNG.
 */
class BackgroundRemovalHandler(private val context: Context) :
    MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "removeBackground") {
            result.notImplemented()
            return
        }
        val inputPath = call.argument<String>("path")
        val outputPath = call.argument<String>("outputPath")
        if (inputPath.isNullOrBlank() || outputPath.isNullOrBlank()) {
            result.error("BG_INPUT_ERROR", "Both path and outputPath are required", null)
            return
        }
        try {
            val inputFile = File(inputPath)
            if (!inputFile.exists()) {
                result.error("BG_FILE_NOT_FOUND", "Input image does not exist", null)
                return
            }
            val image = InputImage.fromFilePath(context, Uri.fromFile(inputFile))
            val options = SubjectSegmenterOptions.Builder()
                .enableForegroundBitmap()
                .build()
            val segmenter = SubjectSegmentation.getClient(options)
            segmenter.process(image)
                .addOnSuccessListener { segmentationResult ->
                    val fg = segmentationResult.foregroundBitmap
                    segmenter.close()
                    if (fg == null) {
                        result.error(
                            "BG_NO_SUBJECT",
                            "Could not isolate a foreground subject in this image.",
                            null,
                        )
                        return@addOnSuccessListener
                    }
                    try {
                        val outFile = File(outputPath)
                        outFile.parentFile?.mkdirs()
                        FileOutputStream(outFile).use { stream ->
                            fg.compress(Bitmap.CompressFormat.PNG, 100, stream)
                        }
                        val width = fg.width
                        val height = fg.height
                        fg.recycle()
                        result.success(
                            mapOf(
                                "path" to outFile.absolutePath,
                                "width" to width,
                                "height" to height,
                            ),
                        )
                    } catch (ioError: Exception) {
                        result.error("BG_SAVE_ERROR", ioError.localizedMessage, null)
                    }
                }
                .addOnFailureListener { error ->
                    segmenter.close()
                    result.error("BG_SEGMENT_ERROR", error.localizedMessage, null)
                }
        } catch (error: Exception) {
            result.error("BG_INPUT_ERROR", error.localizedMessage, null)
        }
    }
}
