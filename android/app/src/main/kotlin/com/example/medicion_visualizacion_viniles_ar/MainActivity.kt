package com.example.medicion_visualizacion_viniles_ar

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.WindowManager
import com.example.medicion_visualizacion_viniles_ar.guard.PocketGuardForegroundService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var proximityListener: SensorEventListener? = null
    private var sensorManager: SensorManager? = null
    private var backgroundEventSink: EventChannel.EventSink? = null
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyLockScreenFlagsFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyLockScreenFlagsFromIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceLabel" -> {
                    val manufacturer = Build.MANUFACTURER?.trim().orEmpty()
                    val model = Build.MODEL?.trim().orEmpty()
                    val label = if (model.lowercase().startsWith(manufacturer.lowercase())) {
                        model
                    } else {
                        "$manufacturer $model".trim()
                    }
                    result.success(label.ifEmpty { "Android" })
                }
                "vibrate" -> {
                    val durationMs = (call.argument<Number>("durationMs") ?: 350).toLong()
                    vibrateDevice(durationMs)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKGROUND_GUARD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startArming" -> {
                    dispatchServiceAction(
                        PocketGuardForegroundService.ACTION_START_ARMING,
                        call,
                        startAsForeground = true,
                    )
                    result.success(true)
                }
                "cancelArming" -> {
                    dispatchServiceAction(
                        PocketGuardForegroundService.ACTION_CANCEL_ARMING,
                        call,
                        startAsForeground = false,
                    )
                    setLockScreenAlertMode(false)
                    result.success(true)
                }
                "updateSettings" -> {
                    dispatchServiceAction(
                        PocketGuardForegroundService.ACTION_UPDATE_SETTINGS,
                        call,
                        startAsForeground = false,
                    )
                    result.success(true)
                }
                "triggerManualSos" -> {
                    dispatchServiceAction(
                        PocketGuardForegroundService.ACTION_TRIGGER_SOS,
                        call,
                        startAsForeground = true,
                    )
                    setLockScreenAlertMode(true)
                    result.success(true)
                }
                "disarm" -> {
                    dispatchServiceAction(
                        PocketGuardForegroundService.ACTION_DISARM,
                        call,
                        startAsForeground = false,
                    )
                    setLockScreenAlertMode(false)
                    result.success(true)
                }
                "getSnapshot" -> {
                    result.success(PocketGuardForegroundService.latestSnapshot)
                }
                "clearPendingIncidents" -> {
                    PocketGuardForegroundService.clearPendingIncidents()
                    result.success(null)
                }
                "getBackgroundReadiness" -> {
                    result.success(
                        mapOf(
                            "notificationsGranted" to areNotificationsGranted(),
                            "ignoringBatteryOptimizations" to isIgnoringBatteryOptimizations(),
                        ),
                    )
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || areNotificationsGranted()) {
                        result.success(true)
                    } else {
                        pendingNotificationPermissionResult = result
                        requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQUEST_POST_NOTIFICATIONS,
                        )
                    }
                }
                "requestIgnoreBatteryOptimizations" -> {
                    requestBatteryOptimizationExemption()
                    result.success(isIgnoringBatteryOptimizations())
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKGROUND_EVENTS_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                backgroundEventSink = events
                PocketGuardForegroundService.stateListener = { payload ->
                    val status = payload["status"] as? String
                    val urgent = status == PocketGuardForegroundService.STATUS_PRE_ALARM ||
                        status == PocketGuardForegroundService.STATUS_TRIGGERED
                    setLockScreenAlertMode(urgent)
                    backgroundEventSink?.success(payload)
                }
                events?.success(PocketGuardForegroundService.latestSnapshot)
            }

            override fun onCancel(arguments: Any?) {
                backgroundEventSink = null
                PocketGuardForegroundService.stateListener = null
            }
        })

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PROXIMITY_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                if (events == null) {
                    return
                }
                val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                val sensor = manager?.getDefaultSensor(Sensor.TYPE_PROXIMITY)
                if (manager == null || sensor == null) {
                    events.error(
                        "NO_PROXIMITY_SENSOR",
                        "El dispositivo no dispone de sensor de proximidad.",
                        null,
                    )
                    return
                }
                sensorManager = manager
                val maxRange = sensor.maximumRange
                val listener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent?) {
                        val distance = event?.values?.firstOrNull() ?: return
                        val isNear = distance < maxRange && distance < 5.0f
                        events.success(if (isNear) 1 else 0)
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                proximityListener = listener
                manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL)
            }

            override fun onCancel(arguments: Any?) {
                val listener = proximityListener
                if (listener != null) {
                    sensorManager?.unregisterListener(listener)
                    proximityListener = null
                }
            }
        })
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationPermissionResult?.success(granted)
            pendingNotificationPermissionResult = null
        }
    }

    private fun dispatchServiceAction(
        action: String,
        call: MethodCall,
        startAsForeground: Boolean,
    ) {
        val intent = Intent(this, PocketGuardForegroundService::class.java).apply {
            this.action = action
            call.argument<Number>("jerkThresholdMs2")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_JERK_THRESHOLD, it.toDouble())
            }
            call.argument<Number>("fusionWindowMs")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_FUSION_WINDOW_MS, it.toLong())
            }
            call.argument<Number>("graceSeconds")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_GRACE_SECONDS, it.toInt())
            }
            call.argument<Number>("fallbackThresholdMs2")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_FALLBACK_THRESHOLD, it.toDouble())
            }
            call.argument<Boolean>("sirenEnabled")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_SIREN_ENABLED, it)
            }
            call.argument<Boolean>("flashlightEnabled")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_FLASHLIGHT_ENABLED, it)
            }
            call.argument<Boolean>("vibrationEnabled")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_VIBRATION_ENABLED, it)
            }
            call.argument<String>("profileCode")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_PROFILE_CODE, it)
            }
            call.argument<String>("profileName")?.let {
                putExtra(PocketGuardForegroundService.EXTRA_PROFILE_NAME, it)
            }
        }
        try {
            if (startAsForeground && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (_: Exception) {
        }
    }

    private fun areNotificationsGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true
        }
        return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun requestBatteryOptimizationExemption() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || isIgnoringBatteryOptimizations()) {
            return
        }
        try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        } catch (_: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (_: Exception) {
            }
        }
    }

    private fun applyLockScreenFlagsFromIntent(intent: Intent?) {
        val status = PocketGuardForegroundService.latestSnapshot["status"] as? String
        val urgent = intent?.getBooleanExtra(PocketGuardForegroundService.EXTRA_WAKE_FOR_ALERT, false) == true ||
            status == PocketGuardForegroundService.STATUS_PRE_ALARM ||
            status == PocketGuardForegroundService.STATUS_TRIGGERED
        setLockScreenAlertMode(urgent)
    }

    private fun setLockScreenAlertMode(enabled: Boolean) {
        runOnUiThread {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
                setShowWhenLocked(enabled)
                setTurnScreenOn(enabled)
            } else {
                @Suppress("DEPRECATION")
                val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                if (enabled) {
                    window.addFlags(flags)
                } else {
                    window.clearFlags(flags)
                }
            }
        }
    }

    private fun vibrateDevice(durationMs: Long) {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                manager?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            } ?: return

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(
                    VibrationEffect.createOneShot(
                        durationMs.coerceIn(50L, 1000L),
                        VibrationEffect.DEFAULT_AMPLITUDE,
                    ),
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs.coerceIn(50L, 1000L))
            }
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        PocketGuardForegroundService.stateListener = null
        val listener = proximityListener
        if (listener != null) {
            sensorManager?.unregisterListener(listener)
            proximityListener = null
        }
        super.onDestroy()
    }

    companion object {
        private const val DEVICE_CHANNEL = "guardian_pocket/device"
        private const val PROXIMITY_CHANNEL = "guardian_pocket/proximity"
        private const val BACKGROUND_GUARD_CHANNEL = "guardian_pocket/background_guard"
        private const val BACKGROUND_EVENTS_CHANNEL = "guardian_pocket/background_events"
        private const val REQUEST_POST_NOTIFICATIONS = 4101
    }
}
