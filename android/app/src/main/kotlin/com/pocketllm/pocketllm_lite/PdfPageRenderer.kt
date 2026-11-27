package com.pocketllm.pocketllm_lite

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileOutputStream

/**
 * Renders PDF pages to PNG images with the platform's PdfRenderer so scanned
 * pages can be read by on-device OCR. Nothing leaves the device and no
 * third-party PDF code is involved.
 */
class PdfPageRenderer(private val cacheDirectory: File) {
    fun pageCount(path: String): Int =
        open(path) { renderer -> renderer.pageCount }

    /** Renders page [index] about [targetWidth] pixels wide and returns the PNG path. */
    fun renderPage(path: String, index: Int, targetWidth: Int): String =
        open(path) { renderer ->
            require(index in 0 until renderer.pageCount) { "Page $index is out of range" }
            val page = renderer.openPage(index)
            try {
                val scale = targetWidth.toFloat() / page.width.toFloat()
                val width = targetWidth.coerceIn(200, 3000)
                val height = (page.height * scale).toInt().coerceIn(200, 4200)
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                // PDFs are transparent by default. OCR needs dark text on white.
                bitmap.eraseColor(Color.WHITE)
                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                val out = File(cacheDirectory, "pdf_page_${System.nanoTime()}.png")
                FileOutputStream(out).use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                bitmap.recycle()
                out.absolutePath
            } finally {
                // Closed explicitly: these classes only implement AutoCloseable
                // on recent Android versions.
                page.close()
            }
        }

    private fun <T> open(path: String, block: (PdfRenderer) -> T): T {
        val descriptor = ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        val renderer = PdfRenderer(descriptor)
        try {
            return block(renderer)
        } finally {
            renderer.close()
            descriptor.close()
        }
    }
}
