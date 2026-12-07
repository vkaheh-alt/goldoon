package __PKG__

import android.Manifest
import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.graphics.ImageFormat
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.CaptureResult
import android.hardware.camera2.TotalCaptureResult
import android.media.ImageReader
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.EventChannel
import java.util.Calendar
import kotlin.math.ln
import kotlin.math.pow

/* کدهای بومی گلدون؛ از MainActivity به کانال‌های Flutter وصل می‌شوند. */

private const val DAY_MS = 24L * 60 * 60 * 1000

/** سنسور نور محیط گوشی (روش اصلی و دقیق‌تر) */
class LightHandler(context: Context) : EventChannel.StreamHandler {
    private val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    val sensor: Sensor? = sm.getDefaultSensor(Sensor.TYPE_LIGHT)
    private var listener: SensorEventListener? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val s = sensor
        if (s == null) {
            events.error("NO_SENSOR", "این گوشی سنسور نور ندارد", null)
            return
        }
        val l = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                events.success(event.values[0].toDouble())
            }
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
        }
        listener = l
        sm.registerListener(l, s, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        listener?.let { sm.unregisterListener(it) }
        listener = null
    }
}

/**
 * لوکس‌متر پشتیبان با دوربین پشت، بدون پیش‌نمایش.
 * از پارامترهای نوردهی خودکار (دیافراگم، زمان نوردهی، ISO) لوکس را تخمین می‌زند:
 * EV100 = log2(N²/t) − log2(ISO/100) ،  lux ≈ 2.5 × 2^EV100  (تقریبی؛ با کالیبراسیون دقیق‌تر می‌شود)
 */
class CameraLuxHandler(private val context: Context) : EventChannel.StreamHandler {
    private val main = Handler(Looper.getMainLooper())
    private var thread: HandlerThread? = null
    private var device: CameraDevice? = null
    private var session: CameraCaptureSession? = null
    private var reader: ImageReader? = null
    private var lastSent = 0L

    @SuppressLint("MissingPermission")
    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        if (context.checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            events.error("NO_PERMISSION", "اجازه‌ی دوربین داده نشده", null)
            return
        }
        val cm = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val id = cm.cameraIdList.firstOrNull {
            cm.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK
        } ?: cm.cameraIdList.firstOrNull()
        if (id == null) {
            events.error("NO_CAMERA", "دوربینی پیدا نشد", null)
            return
        }
        val defaultAperture = cm.getCameraCharacteristics(id)
            .get(CameraCharacteristics.LENS_INFO_AVAILABLE_APERTURES)?.firstOrNull() ?: 1.8f

        val ht = HandlerThread("goldoon-camera-lux").also { it.start() }
        thread = ht
        val h = Handler(ht.looper)
        val r = ImageReader.newInstance(320, 240, ImageFormat.YUV_420_888, 2)
        r.setOnImageAvailableListener({ rd -> rd.acquireLatestImage()?.close() }, h)
        reader = r

        val captureCallback = object : CameraCaptureSession.CaptureCallback() {
            override fun onCaptureCompleted(s: CameraCaptureSession, request: CaptureRequest, result: TotalCaptureResult) {
                val t = result.get(CaptureResult.SENSOR_EXPOSURE_TIME) ?: return // نانوثانیه
                val iso = result.get(CaptureResult.SENSOR_SENSITIVITY) ?: return
                val n = result.get(CaptureResult.LENS_APERTURE) ?: defaultAperture
                val now = SystemClock.elapsedRealtime()
                if (now - lastSent < 300) return
                lastSent = now
                val lux = luxFromExposure(n, t / 1e9, iso)
                main.post { events.success(lux) }
            }
        }

        try {
            cm.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onOpened(cam: CameraDevice) {
                    device = cam
                    try {
                        @Suppress("DEPRECATION")
                        cam.createCaptureSession(listOf(r.surface), object : CameraCaptureSession.StateCallback() {
                            override fun onConfigured(s: CameraCaptureSession) {
                                session = s
                                try {
                                    val req = cam.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                                        addTarget(r.surface)
                                        set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO)
                                        set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
                                    }.build()
                                    s.setRepeatingRequest(req, captureCallback, h)
                                } catch (e: Exception) {
                                    main.post { events.error("CAMERA", e.message, null) }
                                }
                            }

                            override fun onConfigureFailed(s: CameraCaptureSession) {
                                main.post { events.error("CAMERA", "configure failed", null) }
                            }
                        }, h)
                    } catch (e: Exception) {
                        main.post { events.error("CAMERA", e.message, null) }
                    }
                }

                override fun onDisconnected(cam: CameraDevice) {
                    cam.close()
                }

                override fun onError(cam: CameraDevice, error: Int) {
                    cam.close()
                    main.post { events.error("CAMERA", "error $error", null) }
                }
            }, h)
        } catch (e: Exception) {
            events.error("CAMERA", e.message, null)
            close()
        }
    }

    override fun onCancel(arguments: Any?) = close()

    private fun close() {
        try { session?.close() } catch (_: Exception) {}
        try { device?.close() } catch (_: Exception) {}
        try { reader?.close() } catch (_: Exception) {}
        thread?.quitSafely()
        session = null; device = null; reader = null; thread = null
    }

    private fun luxFromExposure(aperture: Float, exposureSeconds: Double, iso: Int): Double {
        if (exposureSeconds <= 0 || iso <= 0 || aperture <= 0) return 0.0
        val ev100 = log2(aperture.toDouble().pow(2) / exposureSeconds) - log2(iso / 100.0)
        return 2.5 * 2.0.pow(ev100)
    }

    private fun log2(x: Double) = ln(x) / ln(2.0)
}

/** یادآور روزانه‌ی آب‌دهی (AlarmManager؛ بدون کتابخانه‌ی اضافه) */
object Reminders {
    const val CHANNEL = "reminders"
    const val ACTION_SNOOZE_ALL = "goldoon.SNOOZE_ALL"
    const val EXTRA_LAUNCH = "goldoon_action"
    private const val PREFS = "goldoon_native"
    private const val NOTIF_ID = 1001

    fun schedule(context: Context, hour: Int, minute: Int, askSoil: Boolean) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt("hour", hour).putInt("minute", minute).putBoolean("askSoil", askSoil).apply()
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            context, 0, Intent(context, ReminderReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val now = Calendar.getInstance()
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour); set(Calendar.MINUTE, minute); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            if (before(now)) add(Calendar.DAY_OF_YEAR, 1)
        }
        am.cancel(pi)
        am.setInexactRepeating(AlarmManager.RTC_WAKEUP, next.timeInMillis, AlarmManager.INTERVAL_DAY, pi)
    }

    fun reschedule(context: Context) {
        val sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        schedule(context, sp.getInt("hour", 9), sp.getInt("minute", 0), sp.getBoolean("askSoil", true))
    }

    private fun isWinter(): Boolean {
        val m = Calendar.getInstance().get(Calendar.MONTH) + 1
        return m == 11 || m == 12 || m == 1 || m == 2
    }

    private fun endOfToday(): Long = Calendar.getInstance().apply {
        set(Calendar.HOUR_OF_DAY, 23); set(Calendar.MINUTE, 59); set(Calendar.SECOND, 59)
    }.timeInMillis

    /** گیاه‌هایی که امروز نوبتشان است: (شناسه، اسم). همان حساب سمت فلاتر: فاصله‌ی فصل اگر یادگیری روشن باشد. */
    fun duePlants(context: Context): List<Pair<Long, String>> {
        val file = context.getDatabasePath("goldoon.db")
        if (!file.exists()) return emptyList()
        val end = endOfToday()
        val winter = isWinter()
        val out = mutableListOf<Pair<Long, String>>()
        try {
            SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READONLY).use { db ->
                val hasV2 = db.rawQuery("PRAGMA table_info(my_plants)", null).use { c ->
                    var found = false
                    while (c.moveToNext()) if (c.getString(1) == "daysWinter") found = true
                    found
                }
                val sql = if (hasV2)
                    "SELECT id, nickname, lastWateredAt, waterEveryDays, snoozedUntil, autoWater, daysSummer, daysWinter FROM my_plants"
                else "SELECT id, nickname, lastWateredAt, waterEveryDays, snoozedUntil FROM my_plants"
                db.rawQuery(sql, null).use { c ->
                    while (c.moveToNext()) {
                        var interval = c.getInt(3)
                        if (hasV2 && c.getInt(5) == 1 && c.getInt(6) > 0 && c.getInt(7) > 0) {
                            interval = if (winter) c.getInt(7) else c.getInt(6)
                        }
                        val next = maxOf(c.getLong(2) + interval * DAY_MS, c.getLong(4))
                        if (next <= end) out.add(c.getLong(0) to c.getString(1))
                    }
                }
            }
        } catch (_: Exception) {
        }
        return out
    }

    /** «فردا» از خود اعلان: همه‌ی گیاه‌های امروز یک روز عقب می‌افتند. */
    fun snoozeAllDue(context: Context) {
        val due = duePlants(context)
        val file = context.getDatabasePath("goldoon.db")
        if (due.isEmpty() || !file.exists()) return
        val tomorrow = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            add(Calendar.DAY_OF_YEAR, 1)
        }.timeInMillis
        try {
            SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE).use { db ->
                db.beginTransaction()
                try {
                    for ((id, _) in due) {
                        db.execSQL("UPDATE my_plants SET snoozedUntil = ? WHERE id = ?", arrayOf<Any>(tomorrow, id))
                        db.execSQL(
                            "INSERT INTO care_logs (plantId, type, at) VALUES (?, 'SNOOZE', ?)",
                            arrayOf<Any>(id, System.currentTimeMillis()),
                        )
                    }
                    db.setTransactionSuccessful()
                } finally {
                    db.endTransaction()
                }
            }
        } catch (_: Exception) {
        }
        (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIF_ID)
    }

    fun notifyDue(context: Context) {
        val due = duePlants(context)
        if (due.isEmpty()) return
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        val askSoil = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean("askSoil", true)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(NotificationChannel(CHANNEL, "یادآور آب‌دهی", NotificationManager.IMPORTANCE_DEFAULT))
        }
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val launch = (context.packageManager.getLaunchIntentForPackage(context.packageName) ?: Intent())
        val openPi = PendingIntent.getActivity(context, 1, Intent(launch), flags)
        val checkIntent = Intent(launch).putExtra(EXTRA_LAUNCH, "check")
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val checkPi = PendingIntent.getActivity(context, 2, checkIntent, flags)
        val snoozePi = PendingIntent.getBroadcast(
            context, 3, Intent(context, ReminderReceiver::class.java).setAction(ACTION_SNOOZE_ALL), flags,
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
        else @Suppress("DEPRECATION") Notification.Builder(context)
        val icon = context.resources.getIdentifier("ic_notification", "drawable", context.packageName)
            .takeIf { it != 0 } ?: context.applicationInfo.icon
        val names = due.map { it.second }
        // لحن برند بَرگا؛ برای یک گیاه اسمش را می‌آوریم
        val title = if (names.size == 1) {
            if (askSoil) "${names[0]} عزیزت شاید تشنه باشه" else "${names[0]} عزیزت تشنه‌ست!"
        } else if (askSoil) "امروز خاک ${toFa(due.size)} گیاه رو چک کن" else "امروز ${toFa(due.size)} گیاه تشنه‌ان"
        val text = if (names.size == 1) {
            if (askSoil) "یه سر به خاکش بزن؛ اگه خشک بود، یه لیوان آب با دمای محیط بهش بده." else "وقتشه یه لیوان آب با دمای محیط بهش بدی."
        } else names.take(3).joinToString("، ") + if (names.size > 3) " و ${toFa(names.size - 3)} تای دیگه" else ""
        @Suppress("DEPRECATION")
        val n = builder
            .setSmallIcon(icon)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(openPi)
            .setAutoCancel(true)
            .addAction(Notification.Action.Builder(0, if (askSoil) "چک می‌کنم" else "باز کن", checkPi).build())
            .addAction(Notification.Action.Builder(0, "فردا", snoozePi).build())
            .build()
        nm.notify(NOTIF_ID, n)
    }

    private fun toFa(n: Int) = n.toString().map { if (it in '0'..'9') "۰۱۲۳۴۵۶۷۸۹"[it - '0'] else it }.joinToString("")
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Reminders.ACTION_SNOOZE_ALL) Reminders.snoozeAllDue(context) else Reminders.notifyDue(context)
    }
}

/** بعد از روشن شدن دوباره‌ی گوشی، یادآور را دوباره تنظیم می‌کند. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) Reminders.reschedule(context)
    }
}
