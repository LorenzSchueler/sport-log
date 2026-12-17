package org.sport_log.sport_log_client

import android.content.res.Resources
import com.mapbox.bindgen.ExpectedFactory
import com.mapbox.common.HttpRequest
import com.mapbox.common.HttpRequestOrResponse
import com.mapbox.common.HttpResponse
import com.mapbox.common.HttpResponseData
import com.mapbox.common.HttpServiceInterceptorInterface
import com.mapbox.common.HttpServiceInterceptorRequestContinuation
import com.mapbox.common.HttpServiceInterceptorResponseContinuation
import org.json.JSONArray
import kotlin.math.PI
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sinh

/**
 * Answers requests for aerial imagery tiles of basemap.at with 404 unless the tile lies inside the
 * area the aerial imagery covers, because basemap.at fills the area outside of Austria with white.
 *
 * `res/raw/austria.json` contains the outline of that area as longitude, latitude pairs, traced
 * from the white fill of the zoom 13 tiles and simplified with a tolerance of 155 m. Higher zoom
 * levels cover slightly less in places, so tiles have to lie inside the outline with a [MARGIN].
 */
class AustrianAerialImageryFilter(resources: Resources) : HttpServiceInterceptorInterface {
    private val lons: DoubleArray
    private val lats: DoubleArray

    init {
        val points = JSONArray(resources.openRawResource(R.raw.austria).bufferedReader().use { it.readText() })
        lons = DoubleArray(points.length()) { points.getJSONArray(it).getDouble(0) }
        lats = DoubleArray(points.length()) { points.getJSONArray(it).getDouble(1) }
    }

    override fun onRequest(
        request: HttpRequest,
        continuation: HttpServiceInterceptorRequestContinuation,
    ) {
        val tile = TILE_URL.matchEntire(request.url)?.destructured
        if (tile == null || covered(tile.component1().toInt(), tile.component3().toInt(), tile.component2().toInt())) {
            continuation.run(HttpRequestOrResponse(request))
        } else {
            val notFound = HttpResponseData(HashMap(), 404, ByteArray(0))
            val response = HttpResponse(request.id ?: 0, request, ExpectedFactory.createValue(notFound))
            continuation.run(HttpRequestOrResponse(response))
        }
    }

    override fun onResponse(
        response: HttpResponse,
        continuation: HttpServiceInterceptorResponseContinuation,
    ) = continuation.run(response)

    /** Whether the tile grown by [MARGIN] lies inside the outline. */
    private fun covered(z: Int, x: Int, y: Int): Boolean {
        val n = (1 shl z).toDouble()
        val dLat = MARGIN / METERS_PER_DEGREE
        val north = latitude(y / n) + dLat
        val south = latitude((y + 1) / n) - dLat
        // the northern edge needs the most degrees of longitude
        val dLon = MARGIN / (METERS_PER_DEGREE * cos(Math.toRadians(north)))
        val west = x / n * 360 - 180 - dLon
        val east = (x + 1) / n * 360 - 180 + dLon
        return contains(west, south) &&
            lons.indices.none { i ->
                val j = (i + 1) % lons.size
                intersects(lons[i], lats[i], lons[j], lats[j], west, south, east, north)
            }
    }

    /** Whether the outline contains the point (ray casting). */
    private fun contains(lon: Double, lat: Double): Boolean {
        var inside = false
        var j = lons.size - 1
        for (i in lons.indices) {
            if ((lats[i] > lat) != (lats[j] > lat) &&
                lon < (lons[j] - lons[i]) * (lat - lats[i]) / (lats[j] - lats[i]) + lons[i]
            ) {
                inside = !inside
            }
            j = i
        }
        return inside
    }

    companion object {
        /**
         * Matches the tile URL in `MapController.addAustrianAerialImagery` and captures z, y and x.
         */
        private val TILE_URL = Regex(
            """https://mapsneu\.wien\.gv\.at/basemap/bmaporthofoto30cm/normal/google3857/(\d+)/(\d+)/(\d+)\.jpeg""",
        )
        private const val MARGIN = 300.0
        private const val METERS_PER_DEGREE = 111_320.0

        /** The latitude of the web mercator tile edge at [y] in [0, 1]. */
        private fun latitude(y: Double) = Math.toDegrees(atan(sinh(PI * (1 - 2 * y))))

        /** Whether the segment intersects the rectangle (Liang-Barsky clipping). */
        private fun intersects(
            x0: Double, y0: Double, x1: Double, y1: Double,
            minX: Double, minY: Double, maxX: Double, maxY: Double,
        ): Boolean {
            if (max(x0, x1) < minX || min(x0, x1) > maxX || max(y0, y1) < minY || min(y0, y1) > maxY) {
                return false
            }
            val dx = x1 - x0
            val dy = y1 - y0
            var t0 = 0.0
            var t1 = 1.0
            for ((p, q) in arrayOf(-dx to x0 - minX, dx to maxX - x0, -dy to y0 - minY, dy to maxY - y0)) {
                if (p == 0.0) {
                    if (q < 0) return false
                } else {
                    val r = q / p
                    if (p < 0) {
                        if (r > t1) return false
                        if (r > t0) t0 = r
                    } else {
                        if (r < t0) return false
                        if (r < t1) t1 = r
                    }
                }
            }
            return true
        }
    }
}
