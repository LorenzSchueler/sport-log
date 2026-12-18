package org.sport_log.sport_log_client

import android.os.Bundle
import com.mapbox.common.HttpServiceFactory
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        HttpServiceFactory.setHttpServiceInterceptor(SlopeTiles())
    }
}
