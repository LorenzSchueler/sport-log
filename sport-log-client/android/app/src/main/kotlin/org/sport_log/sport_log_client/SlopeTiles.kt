package org.sport_log.sport_log_client

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import com.mapbox.bindgen.ExpectedFactory
import com.mapbox.common.HttpRequest
import com.mapbox.common.HttpRequestOrResponse
import com.mapbox.common.HttpResponse
import com.mapbox.common.HttpResponseData
import com.mapbox.common.HttpServiceInterceptorInterface
import com.mapbox.common.HttpServiceInterceptorRequestContinuation
import com.mapbox.common.HttpServiceInterceptorResponseContinuation
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.cosh
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt
import kotlin.math.tan

/**
 * Turns the Terrarium elevation tiles of Mapterhorn that `MapController.enableSlope` requests into
 * PNG tiles that color the slope in the classes of `SlopeLegend`.
 */
class SlopeTiles : HttpServiceInterceptorInterface {
    override fun onRequest(
        request: HttpRequest,
        continuation: HttpServiceInterceptorRequestContinuation,
    ) = continuation.run(HttpRequestOrResponse(request))

    override fun onResponse(
        response: HttpResponse,
        continuation: HttpServiceInterceptorResponseContinuation,
    ) {
        val tile = TILE_URL.matchEntire(response.request.url)?.destructured
        val data = response.result.value
        if (tile == null || data == null || data.code != 200) {
            continuation.run(response)
            return
        }
        EXECUTOR.execute {
            val elevation = BitmapFactory.decodeByteArray(data.data, 0, data.data.size)
            if (elevation == null) {
                continuation.run(response)
                return@execute
            }
            val (z, _, y) = tile
            val headers = HashMap(data.headers)
            headers["content-type"] = "image/png"
            headers.remove("content-length")
            val slope = HttpResponseData(headers, data.code, slope(elevation, z.toInt(), y.toInt()))
            continuation.run(HttpResponse(response.requestId, response.request, ExpectedFactory.createValue(slope)))
        }
    }

    companion object {
        /** Matches the tile URL in `MapController.enableSlope` and captures z, x and y. */
        private val TILE_URL = Regex("""https://tiles\.mapterhorn\.com/(\d+)/(\d+)/(\d+)\.webp#slope""")

        /** Converts two tiles at a time without blocking the thread of the HTTP service. */
        private val EXECUTOR = Executors.newFixedThreadPool(2)

        private const val EARTH_CIRCUMFERENCE = 40_075_016.686
        private val TAN_30 = tan(Math.toRadians(30.0))
        private val TAN_35 = tan(Math.toRadians(35.0))
        private val TAN_40 = tan(Math.toRadians(40.0))
        private val TAN_45 = tan(Math.toRadians(45.0))
        private val YELLOW = 0xFFFFF100.toInt()
        private val ORANGE = 0xFFFF9F00.toInt()
        private val RED = 0xFFFF0000.toInt()
        private val PURPLE = 0xFFAD07FF.toInt()

        /** A PNG of the slope of the Terrarium [elevation] tile at [z] and [y]. */
        private fun slope(elevation: Bitmap, z: Int, y: Int): ByteArray {
            val size = elevation.width
            val pixels = IntArray(size * size)
            elevation.getPixels(pixels, 0, size, 0, 0, size, size)
            // Terrarium without its offset, which cancels out in differences
            val heights = FloatArray(pixels.size) {
                val p = pixels[it]
                (p shr 16 and 0xff) * 256f + (p shr 8 and 0xff) + (p and 0xff) / 256f
            }
            val colors = IntArray(pixels.size)
            val n = 1 shl z
            for (row in 0 until size) {
                // a pixel shrinks with the cosine of the latitude, which is 1 / cosh of the
                // mercator y in radians
                val pixel = EARTH_CIRCUMFERENCE / n / size / cosh(PI * (1 - 2 * (y + (row + 0.5) / size) / n))
                // central differences, one-sided at the edges of the tile
                val up = max(row - 1, 0)
                val down = min(row + 1, size - 1)
                for (col in 0 until size) {
                    val left = max(col - 1, 0)
                    val right = min(col + 1, size - 1)
                    val dx = (heights[row * size + right] - heights[row * size + left]) / (right - left)
                    val dy = (heights[down * size + col] - heights[up * size + col]) / (down - up)
                    val tangent = sqrt(dx * dx + dy * dy) / pixel
                    colors[row * size + col] = when {
                        tangent >= TAN_45 -> PURPLE
                        tangent >= TAN_40 -> RED
                        tangent >= TAN_35 -> ORANGE
                        tangent >= TAN_30 -> YELLOW
                        else -> 0
                    }
                }
            }
            val png = ByteArrayOutputStream()
            Bitmap.createBitmap(colors, size, size, Bitmap.Config.ARGB_8888)
                .compress(Bitmap.CompressFormat.PNG, 100, png)
            return png.toByteArray()
        }
    }
}
