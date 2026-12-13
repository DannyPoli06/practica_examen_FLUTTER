package com.example.medicion_visualizacion_viniles_ar

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var proximityListener: SensorEventListener? = null
    private var sensorManager: SensorManager? = null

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
    }
}
