package com.example.kora

import android.content.ClipData
import android.content.ContentResolver
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import kotlin.math.roundToInt

class PetPhotoFileProvider : FileProvider()

class MainActivity : FlutterActivity() {
    private class PhotoRequest(
        val code: Int,
        val result: MethodChannel.Result,
        val file: File?,
        val output: Uri?,
    )

    private val photoWorker = Executors.newSingleThreadExecutor()
    private val captureDirectory: File get() = File(cacheDir, "pet_captures")
    private var photoChannel: MethodChannel? = null
    private var pendingPhoto: PhotoRequest? = null
    private var nextRequestCode = FIRST_PHOTO_REQUEST

    override fun onCreate(savedInstanceState: Bundle?) {
        nextRequestCode = savedInstanceState?.getInt(NEXT_REQUEST, FIRST_PHOTO_REQUEST)
            ?: FIRST_PHOTO_REQUEST
        super.onCreate(savedInstanceState)
        // The old Flutter result cannot be resumed after process recreation.
        captureDirectory.listFiles()?.forEach { file ->
            if (file.isFile && file.name.startsWith("capture-")) file.delete()
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        outState.putInt(NEXT_REQUEST, nextRequestCode)
        super.onSaveInstanceState(outState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        photoChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kora/pet_photo")
        photoChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "capture" -> startPhoto(capture = true, result = result)
                "pick" -> startPhoto(capture = false, result = result)
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        photoChannel?.setMethodCallHandler(null)
        photoChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun startPhoto(capture: Boolean, result: MethodChannel.Result) {
        if (pendingPhoto != null) {
            result.error("unavailable", null, null)
            return
        }

        var file: File? = null
        var output: Uri? = null
        val errorCode = try {
            val intent = if (capture) {
                val directory = captureDirectory
                if (!directory.isDirectory && !directory.mkdirs()) {
                    throw IOException("Cannot create the pet capture directory")
                }
                file = File.createTempFile("capture-", ".jpg", directory)
                val uri = FileProvider.getUriForFile(this, "$packageName.pet_photo", file)
                output = uri
                Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, uri)
                    clipData = ClipData.newRawUri("Pet photo", uri)
                    addFlags(CAPTURE_GRANT)
                }
            } else {
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "image/*"
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            }
            val request = PhotoRequest(nextRequestCode, result, file, output)
            // A result from a recreated Activity must not match a new selection.
            nextRequestCode = if (nextRequestCode == LAST_PHOTO_REQUEST) {
                FIRST_PHOTO_REQUEST
            } else {
                nextRequestCode + 1
            }
            pendingPhoto = request
            startActivityForResult(intent, request.code)
            return
        } catch (_: SecurityException) {
            "permissionDenied"
        } catch (_: Exception) {
            "unavailable"
        }
        pendingPhoto = null
        releaseCapture(file, output)
        result.error(errorCode, null, null)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val request = pendingPhoto ?: return
        if (request.code != requestCode) return

        if (resultCode == RESULT_CANCELED) {
            completePhoto(request) { it.success(null) }
            return
        }
        if (resultCode != RESULT_OK) {
            completePhoto(request) { it.error("unavailable", null, null) }
            return
        }
        val uri = request.output ?: data?.data
        if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) {
            completePhoto(request) { it.error("unreadable", null, null) }
            return
        }

        photoWorker.execute {
            val encoded = runCatching { encodePhoto(uri) }
            runOnUiThread {
                completePhoto(request) { result ->
                    encoded.fold(
                        onSuccess = { result.success(it) },
                        onFailure = { error ->
                            val code = if (error is SecurityException) "permissionDenied" else "unreadable"
                            result.error(code, null, null)
                        },
                    )
                }
            }
        }
    }

    private fun completePhoto(request: PhotoRequest, reply: (MethodChannel.Result) -> Unit) {
        if (pendingPhoto !== request) return
        pendingPhoto = null
        releaseCapture(request.file, request.output)
        reply(request.result)
    }

    private fun releaseCapture(file: File?, output: Uri?) {
        if (output != null) {
            try {
                revokeUriPermission(output, CAPTURE_GRANT)
            } catch (_: SecurityException) {
                // The grant may already have expired with the camera activity.
            }
        }
        file?.delete()
    }

    override fun onDestroy() {
        pendingPhoto?.let { request ->
            completePhoto(request) { it.error("unavailable", null, null) }
        }
        photoWorker.shutdown()
        super.onDestroy()
    }

    private fun encodePhoto(uri: Uri): Map<String, ByteArray> {
        val full = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(contentResolver, uri)) { decoder, info, _ ->
                val (width, height) = dimensionsWithin(info.size.width, info.size.height, PHOTO_SIDE)
                decoder.setTargetSize(width, height)
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        } else {
            decodeLegacyPhoto(uri)
        }

        try {
            val photoJpeg = encodeJpeg(full)
            val thumbnail = resizeWithin(full, THUMBNAIL_SIDE)
            try {
                return mapOf("photoJpeg" to photoJpeg, "thumbnailJpeg" to encodeJpeg(thumbnail))
            } finally {
                if (thumbnail !== full) thumbnail.recycle()
            }
        } finally {
            full.recycle()
        }
    }

    private fun decodeLegacyPhoto(uri: Uri): Bitmap {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        openPhoto(uri).use { BitmapFactory.decodeStream(it, null, options) }
        val longestSide = maxOf(options.outWidth, options.outHeight)
        if (longestSide <= 0) throw IOException("Unknown image dimensions")

        val orientation = try {
            openPhoto(uri).use { input ->
                ExifInterface(input).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL,
                )
            }
        } catch (_: IOException) {
            ExifInterface.ORIENTATION_NORMAL
        }
        val matrix = orientationMatrix(orientation)
        options.inJustDecodeBounds = false
        options.inSampleSize = 1
        while (longestSide / options.inSampleSize / 2 >= PHOTO_SIDE) {
            options.inSampleSize *= 2
        }
        val decoded = openPhoto(uri).use { BitmapFactory.decodeStream(it, null, options) }
            ?: throw IOException("Cannot decode the selected image")
        val scaled = try {
            resizeWithin(decoded, PHOTO_SIDE)
        } catch (error: Exception) {
            decoded.recycle()
            throw error
        }
        if (scaled !== decoded) decoded.recycle()
        if (matrix.isIdentity) return scaled

        try {
            return Bitmap.createBitmap(scaled, 0, 0, scaled.width, scaled.height, matrix, true)
        } finally {
            scaled.recycle()
        }
    }

    private fun openPhoto(uri: Uri) =
        contentResolver.openInputStream(uri) ?: throw IOException("Cannot open the selected image")

    private fun orientationMatrix(orientation: Int) = Matrix().apply {
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> setScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> setScale(1f, -1f)
            ExifInterface.ORIENTATION_ROTATE_90 -> setRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> setRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> setRotate(270f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                setRotate(90f)
                postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                setRotate(-90f)
                postScale(-1f, 1f)
            }
        }
    }

    private fun dimensionsWithin(width: Int, height: Int, maxSide: Int): Pair<Int, Int> {
        val longest = maxOf(width, height)
        if (longest <= maxSide) return width to height
        val scale = maxSide.toDouble() / longest
        return (width * scale).roundToInt().coerceAtLeast(1) to
            (height * scale).roundToInt().coerceAtLeast(1)
    }

    private fun resizeWithin(bitmap: Bitmap, maxSide: Int): Bitmap {
        val (width, height) = dimensionsWithin(bitmap.width, bitmap.height, maxSide)
        if (width == bitmap.width && height == bitmap.height) return bitmap
        return Bitmap.createScaledBitmap(bitmap, width, height, true)
    }

    private fun encodeJpeg(bitmap: Bitmap): ByteArray = ByteArrayOutputStream().use { output ->
        if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 90, output)) {
            throw IOException("Cannot encode the selected image")
        }
        output.toByteArray()
    }

    private companion object {
        const val PHOTO_SIDE = 1600
        const val THUMBNAIL_SIDE = 160
        const val FIRST_PHOTO_REQUEST = 0x4B00
        const val LAST_PHOTO_REQUEST = 0x4BFF
        const val NEXT_REQUEST = "pet_photo.next_request"
        const val CAPTURE_GRANT =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
