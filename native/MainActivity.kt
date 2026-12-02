package __PKG__

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** فعالیت اصلی؛ کانال‌های بومی گلدون (سنسور نور، لوکس دوربین، یادآور) را ثبت می‌کند. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val light = LightHandler(applicationContext)
        EventChannel(messenger, "goldoon/light").setStreamHandler(light)
        EventChannel(messenger, "goldoon/cameraLux").setStreamHandler(CameraLuxHandler(applicationContext))
        MethodChannel(messenger, "goldoon/native").setMethodCallHandler { call, result ->
            when (call.method) {
                "lightInfo" -> result.success(
                    mapOf("available" to (light.sensor != null), "maxRange" to (light.sensor?.maximumRange?.toDouble() ?: 0.0))
                )
                "scheduleReminders" -> {
                    Reminders.schedule(applicationContext, call.argument<Int>("hour") ?: 9)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
