package com.billpay.billpay

import android.graphics.Rect
import androidx.core.view.ViewCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "billpay/gestures")
      .setMethodCallHandler { call, result ->
        if (call.method == "exclude") {
          val v = window.decorView
          v.post {
            val d = resources.displayMetrics.density
            val edge = (28 * d).toInt()
            val span = (200 * d).toInt()
            val top = ((v.height - span) / 2).coerceAtLeast(0)
            ViewCompat.setSystemGestureExclusionRects(
              v,
              listOf(
                Rect(0, top, edge, top + span),
                Rect(v.width - edge, top, v.width, top + span),
              ),
            )
          }
          result.success(null)
        } else {
          result.notImplemented()
        }
      }
  }
}
