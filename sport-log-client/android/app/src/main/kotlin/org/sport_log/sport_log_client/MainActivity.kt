package org.sport_log.sport_log_client

import android.os.Bundle
import com.mapbox.common.HttpRequest
import com.mapbox.common.HttpResponse
import com.mapbox.common.HttpServiceFactory
import com.mapbox.common.HttpServiceInterceptorInterface
import com.mapbox.common.HttpServiceInterceptorRequestContinuation
import com.mapbox.common.HttpServiceInterceptorResponseContinuation
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val aerialImageryFilter = AustrianAerialImageryFilter(resources)
        val slopeTiles = SlopeTiles()
        // Mapbox takes a single interceptor; the aerial imagery filter only answers requests and
        // the slope tiles only change responses
        HttpServiceFactory.setHttpServiceInterceptor(object : HttpServiceInterceptorInterface {
            override fun onRequest(
                request: HttpRequest,
                continuation: HttpServiceInterceptorRequestContinuation,
            ) = aerialImageryFilter.onRequest(request, continuation)

            override fun onResponse(
                response: HttpResponse,
                continuation: HttpServiceInterceptorResponseContinuation,
            ) = slopeTiles.onResponse(response, continuation)
        })
    }
}
