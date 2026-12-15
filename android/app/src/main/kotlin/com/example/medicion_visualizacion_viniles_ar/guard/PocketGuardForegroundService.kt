package com.example.medicion_visualizacion_viniles_ar.guard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import com.example.medicion_visualizacion_viniles_ar.MainActivity
import com.example.medicion_visualizacion_viniles_ar.R
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sqrt

class PocketGuardForegroundService : Service(), SensorEventListener {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var sensorManager: SensorManager? = null
    private var accelerometerSensor: Sensor? = null
    private var proximitySensor: Sensor? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var mediaPlayer: MediaPlayer? = null
    private var backCameraId: String? = null

    private var emaInitialized = false
    private var gx = 0.0
    private var gy = 0.0
    private var gz = 0.0

    private var jerkThresholdMs2 = 12.0
    private var fusionWindowMs = 1500L
    private var graceSeconds = 3
    private var fallbackThresholdMs2 = 18.0
    private var sirenEnabled = true
    private var flashlightEnabled = true
    private var vibrationEnabled = true
    private var profileCode = "crowded_transit"
    private var profileName = "Transporte lleno"

    private var status = STATUS_DISARMED
    private var detectionMode = "full_fusion"
    private var armingSecondsRemaining = 0
    private var graceSecondsRemaining = 0
    private var currentAccelerationMs2 = 0.0
    private var peakAccelerationMs2 = 0.0
    private var accelerometerAvailable = false
    private var proximityAvailable = false
    private var usingFallbackMode = false
    private var isProximityNear = false
    private var wasProximityNear = false
    private var lastJerkAtMs: Long? = null
    private var lastUncoveredAtMs: Long? = null
    private var lastErrorMessage: String? = null
    private var statusNoticeMessage: String? = null
    private var torchOn = false
    private var lastEmitAtMs = 0L

    private var armingRunnable: Runnable? = null
    private var graceRunnable: Runnable? = null
    private var proximityFallbackRunnable: Runnable? = null
    private var flashStrobeRunnable: Runnable? = null
    private var vibrationRunnable: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        accelerometerSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        proximitySensor = sensorManager?.getDefaultSensor(Sensor.TYPE_PROXIMITY)
        backCameraId = resolveBackFlashCameraId()
        ensureNotificationChannels()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: return START_NOT_STICKY
        when (action) {
            ACTION_START_ARMING -> {
                applySettingsFromIntent(intent)
                startArmingFlow()
            }
            ACTION_UPDATE_SETTINGS -> {
                applySettingsFromIntent(intent)
                emitStateSnapshot(force = true)
            }
            ACTION_CANCEL_ARMING -> {
                stopGuardAndSelf(notice = null)
            }
            ACTION_TRIGGER_SOS -> {
                applySettingsFromIntent(intent)
                triggerManualSosFlow()
            }
            ACTION_DISARM -> {
                stopGuardAndSelf(notice = "Guardia desactivada correctamente.")
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        cancelAllRunnables()
        unregisterSensors()
        stopSiren()
        stopFlashStrobe()
        releaseCpuWakeLock()
        super.onDestroy()
    }

    private fun applySettingsFromIntent(intent: Intent) {
        if (intent.hasExtra(EXTRA_JERK_THRESHOLD)) {
            jerkThresholdMs2 = intent.getDoubleExtra(EXTRA_JERK_THRESHOLD, jerkThresholdMs2)
        }
        if (intent.hasExtra(EXTRA_FUSION_WINDOW_MS)) {
            fusionWindowMs = intent.getLongExtra(EXTRA_FUSION_WINDOW_MS, fusionWindowMs)
        }
        if (intent.hasExtra(EXTRA_GRACE_SECONDS)) {
            graceSeconds = intent.getIntExtra(EXTRA_GRACE_SECONDS, graceSeconds).coerceAtLeast(1)
        }
        if (intent.hasExtra(EXTRA_FALLBACK_THRESHOLD)) {
            fallbackThresholdMs2 = intent.getDoubleExtra(EXTRA_FALLBACK_THRESHOLD, fallbackThresholdMs2)
        }
        if (intent.hasExtra(EXTRA_SIREN_ENABLED)) {
            sirenEnabled = intent.getBooleanExtra(EXTRA_SIREN_ENABLED, sirenEnabled)
        }
        if (intent.hasExtra(EXTRA_FLASHLIGHT_ENABLED)) {
            flashlightEnabled = intent.getBooleanExtra(EXTRA_FLASHLIGHT_ENABLED, flashlightEnabled)
        }
        if (intent.hasExtra(EXTRA_VIBRATION_ENABLED)) {
            vibrationEnabled = intent.getBooleanExtra(EXTRA_VIBRATION_ENABLED, vibrationEnabled)
        }
        intent.getStringExtra(EXTRA_PROFILE_CODE)?.let { profileCode = it }
        intent.getStringExtra(EXTRA_PROFILE_NAME)?.let { profileName = it }
    }

    private fun startArmingFlow() {
        cancelAllRunnables()
        stopSiren()
        stopFlashStrobe()
        acquireCpuWakeLock()
        registerSensors()

        status = STATUS_ARMING
        statusNoticeMessage = null
        lastErrorMessage = null
        armingSecondsRemaining = 3
        graceSecondsRemaining = 0
        peakAccelerationMs2 = 0.0
        lastJerkAtMs = null
        lastUncoveredAtMs = null

        promoteToForeground(
            urgent = false,
            title = "GuardianPocket preparando",
            content = "Guarda el teléfono en el bolsillo (3 s)...",
        )
        emitStateSnapshot(force = true)

        val runnable = object : Runnable {
            override fun run() {
                armingSecondsRemaining -= 1
                if (armingSecondsRemaining <= 0) {
                    completeArming()
                } else {
                    updateForegroundNotification(
                        urgent = false,
                        title = "GuardianPocket preparando",
                        content = "Guarda el teléfono en el bolsillo ($armingSecondsRemaining s)...",
                    )
                    emitStateSnapshot(force = true)
                    mainHandler.postDelayed(this, 1000L)
                }
            }
        }
        armingRunnable = runnable
        mainHandler.postDelayed(runnable, 1000L)
    }

    private fun completeArming() {
        armingRunnable = null
        if (!usingFallbackMode && !isProximityNear) {
            stopGuardAndSelf(
                notice = "Coloca el teléfono dentro del bolsillo o mochila para activar",
            )
            return
        }

        status = STATUS_ARMED
        statusNoticeMessage = null
        peakAccelerationMs2 = 0.0
        lastJerkAtMs = null
        lastUncoveredAtMs = null
        wasProximityNear = isProximityNear

        val modeLabel = if (usingFallbackMode) {
            "Modo Solo Acelerómetro activo en segundo plano."
        } else {
            "Vigilancia activa en bolsillo con pantalla apagada."
        }
        updateForegroundNotification(
            urgent = false,
            title = "GuardianPocket · Vigilancia activa",
            content = modeLabel,
        )
        emitStateSnapshot(force = true)
    }

    private fun enterPreAlarm(mode: String) {
        if (status != STATUS_ARMED) {
            return
        }
        cancelAllRunnables()
        status = STATUS_PRE_ALARM
        detectionMode = mode
        graceSecondsRemaining = graceSeconds.coerceAtLeast(1)

        if (vibrationEnabled) {
            vibrateOnce(250L)
        }

        promoteToForeground(
            urgent = true,
            title = "¡Extracción detectada!",
            content = "Ingresa tu PIN en $graceSecondsRemaining s para cancelar la alarma.",
        )
        launchLockScreenActivity()
        emitStateSnapshot(force = true)

        val runnable = object : Runnable {
            override fun run() {
                graceSecondsRemaining -= 1
                if (graceSecondsRemaining <= 0) {
                    triggerAlarmFlow(
                        mode = detectionMode,
                        outcome = "alarm_triggered",
                        notes = if (detectionMode == "accelerometer_fallback") {
                            "Tirón brusco detectado en segundo plano sin PIN a tiempo."
                        } else {
                            "Tirón y extracción del bolsillo detectados en segundo plano sin PIN."
                        },
                    )
                } else {
                    if (vibrationEnabled) {
                        vibrateOnce(220L)
                    }
                    updateForegroundNotification(
                        urgent = true,
                        title = "¡Extracción detectada!",
                        content = "Ingresa tu PIN en $graceSecondsRemaining s para cancelar la alarma.",
                    )
                    emitStateSnapshot(force = true)
                    mainHandler.postDelayed(this, 1000L)
                }
            }
        }
        graceRunnable = runnable
        mainHandler.postDelayed(runnable, 1000L)
    }

    private fun triggerManualSosFlow() {
        cancelAllRunnables()
        acquireCpuWakeLock()
        registerSensors()
        peakAccelerationMs2 = currentAccelerationMs2
        triggerAlarmFlow(
            mode = "manual_sos",
            outcome = "manual_sos",
            notes = "Activación manual de SOS desde Guardia Activa.",
        )
    }

    private fun triggerAlarmFlow(mode: String, outcome: String, notes: String) {
        cancelCountdownRunnables()
        status = STATUS_TRIGGERED
        detectionMode = mode
        graceSecondsRemaining = 0

        if (sirenEnabled) {
            startSiren()
        }
        if (flashlightEnabled) {
            startFlashStrobe()
        }
        if (vibrationEnabled) {
            startAlarmVibration()
        }

        pendingIncidents.add(
            mapOf(
                "occurredAtMs" to System.currentTimeMillis(),
                "peakAccelerationMs2" to peakAccelerationMs2,
                "profileCode" to profileCode,
                "profileName" to profileName,
                "detectionMode" to mode,
                "outcome" to outcome,
                "deviceLabel" to resolveDeviceLabel(),
                "notes" to notes,
            ),
        )

        promoteToForeground(
            urgent = true,
            title = "ALARMA ACTIVA · GuardianPocket",
            content = "Toca aquí e ingresa tu PIN para silenciar la alarma.",
        )
        launchLockScreenActivity()
        emitStateSnapshot(force = true)
    }

    private fun stopGuardAndSelf(notice: String?) {
        cancelAllRunnables()
        unregisterSensors()
        stopSiren()
        stopFlashStrobe()
        releaseCpuWakeLock()

        status = STATUS_DISARMED
        armingSecondsRemaining = 0
        graceSecondsRemaining = 0
        lastJerkAtMs = null
        lastUncoveredAtMs = null
        peakAccelerationMs2 = 0.0
        statusNoticeMessage = notice

        emitStateSnapshot(force = true)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun registerSensors() {
        emaInitialized = false
        val manager = sensorManager ?: return
        val accel = accelerometerSensor
        if (accel != null) {
            manager.registerListener(this, accel, SensorManager.SENSOR_DELAY_GAME)
        } else {
            accelerometerAvailable = false
            lastErrorMessage = "Acelerómetro no disponible en este dispositivo."
        }

        val prox = proximitySensor
        if (prox != null) {
            manager.registerListener(this, prox, SensorManager.SENSOR_DELAY_NORMAL)
            scheduleProximityFallback()
        } else {
            proximityAvailable = false
            usingFallbackMode = true
            isProximityNear = false
            lastErrorMessage = "Sensor de proximidad no disponible; modo solo acelerómetro activo."
        }
    }

    private fun unregisterSensors() {
        sensorManager?.unregisterListener(this)
    }

    private fun scheduleProximityFallback() {
        proximityFallbackRunnable?.let { mainHandler.removeCallbacks(it) }
        val runnable = Runnable {
            if (!proximityAvailable) {
                usingFallbackMode = true
                isProximityNear = false
                lastErrorMessage = "Sensor de proximidad sin respuesta; modo solo acelerómetro activo."
                emitStateSnapshot(force = true)
            }
        }
        proximityFallbackRunnable = runnable
        mainHandler.postDelayed(runnable, 2000L)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val sensorEvent = event ?: return
        val nowMs = System.currentTimeMillis()

        when (sensorEvent.sensor.type) {
            Sensor.TYPE_ACCELEROMETER -> {
                val x = sensorEvent.values[0].toDouble()
                val y = sensorEvent.values[1].toDouble()
                val z = sensorEvent.values[2].toDouble()
                val net = filterEma(x, y, z)
                accelerometerAvailable = true
                currentAccelerationMs2 = net

                if (status == STATUS_ARMED) {
                    peakAccelerationMs2 = max(peakAccelerationMs2, net)
                    if (usingFallbackMode) {
                        if (net > fallbackThresholdMs2) {
                            enterPreAlarm("accelerometer_fallback")
                            return
                        }
                    } else {
                        if (net > jerkThresholdMs2) {
                            lastJerkAtMs = nowMs
                        }
                        evaluateFusionLocked(nowMs)
                    }
                }
                emitStateSnapshot(force = false)
            }
            Sensor.TYPE_PROXIMITY -> {
                proximityFallbackRunnable?.let { mainHandler.removeCallbacks(it) }
                proximityFallbackRunnable = null
                val maxRange = proximitySensor?.maximumRange ?: 5.0f
                val distance = sensorEvent.values.firstOrNull() ?: maxRange
                val near = distance < maxRange && distance < 5.0f
                val changed = !proximityAvailable || isProximityNear != near || usingFallbackMode

                proximityAvailable = true
                usingFallbackMode = false
                if (lastErrorMessage?.contains("proximidad", ignoreCase = true) == true) {
                    lastErrorMessage = null
                }

                val previouslyNear = isProximityNear
                isProximityNear = near

                if (status == STATUS_ARMED) {
                    if (previouslyNear && !near) {
                        lastUncoveredAtMs = nowMs
                    }
                    evaluateFusionLocked(nowMs)
                }

                wasProximityNear = near
                if (changed) {
                    emitStateSnapshot(force = true)
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun evaluateFusionLocked(nowMs: Long) {
        val jerkAt = lastJerkAtMs ?: return
        val uncoveredAt = lastUncoveredAtMs ?: return
        if (!isProximityNear && abs(jerkAt - uncoveredAt) <= fusionWindowMs) {
            if (abs(nowMs - max(jerkAt, uncoveredAt)) <= fusionWindowMs + 400L) {
                enterPreAlarm("full_fusion")
            }
        }
    }

    private fun filterEma(x: Double, y: Double, z: Double): Double {
        if (!emaInitialized) {
            gx = x
            gy = y
            gz = z
            emaInitialized = true
            return 0.0
        }
        gx = 0.8 * gx + 0.2 * x
        gy = 0.8 * gy + 0.2 * y
        gz = 0.8 * gz + 0.2 * z
        val ax = x - gx
        val ay = y - gy
        val az = z - gz
        return sqrt(ax * ax + ay * ay + az * az)
    }

    private fun startSiren() {
        stopSiren()
        try {
            // val afd = assets.openFd("flutter_assets/assets/audio/siren.wav")
            val afd = assets.openFd("flutter_assets/assets/audio/alerta_sonido.mp3")
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                isLooping = true
                setVolume(1.0f, 1.0f)
                prepare()
                start()
            }
            afd.close()
            mediaPlayer = player
        } catch (e: Exception) {
            lastErrorMessage = "No se pudo reproducir la sirena en segundo plano: ${e.message}"
        }
    }

    private fun stopSiren() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
    }

    private fun resolveBackFlashCameraId(): String? {
        return try {
            val manager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return null
            manager.cameraIdList.firstOrNull { id ->
                val chars = manager.getCameraCharacteristics(id)
                val hasFlash = chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                val facing = chars.get(CameraCharacteristics.LENS_FACING)
                hasFlash && facing == CameraCharacteristics.LENS_FACING_BACK
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun startFlashStrobe() {
        stopFlashStrobe()
        val cameraId = backCameraId ?: resolveBackFlashCameraId().also { backCameraId = it }
        if (cameraId == null) {
            lastErrorMessage = "Flash LED no disponible en este dispositivo."
            return
        }
        val runnable = object : Runnable {
            override fun run() {
                if (status != STATUS_TRIGGERED) {
                    setTorchSafe(cameraId, false)
                    return
                }
                val nextState = !torchOn
                val ok = setTorchSafe(cameraId, nextState)
                if (ok) {
                    mainHandler.postDelayed(this, 300L)
                }
            }
        }
        flashStrobeRunnable = runnable
        mainHandler.post(runnable)
    }

    private fun stopFlashStrobe() {
        flashStrobeRunnable?.let { mainHandler.removeCallbacks(it) }
        flashStrobeRunnable = null
        val cameraId = backCameraId
        if (cameraId != null && torchOn) {
            setTorchSafe(cameraId, false)
        }
    }

    private fun setTorchSafe(cameraId: String, enabled: Boolean): Boolean {
        return try {
            val manager = getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return false
            manager.setTorchMode(cameraId, enabled)
            torchOn = enabled
            true
        } catch (e: Exception) {
            torchOn = false
            lastErrorMessage = "Error de flash LED: ${e.message}"
            false
        }
    }

    private fun startAlarmVibration() {
        vibrationRunnable?.let { mainHandler.removeCallbacks(it) }
        val runnable = object : Runnable {
            override fun run() {
                if (status != STATUS_TRIGGERED) {
                    return
                }
                vibrateOnce(420L)
                mainHandler.postDelayed(this, 800L)
            }
        }
        vibrationRunnable = runnable
        mainHandler.post(runnable)
    }

    private fun vibrateOnce(durationMs: Long) {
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

    private fun acquireCpuWakeLock() {
        if (wakeLock?.isHeld == true) {
            return
        }
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "GuardianPocket:GuardCpuWakeLock",
            ).apply {
                setReferenceCounted(false)
                acquire(4L * 60L * 60L * 1000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseCpuWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    private fun launchLockScreenActivity() {
        try {
            val intent = Intent(this, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
                )
                putExtra(EXTRA_WAKE_FOR_ALERT, true)
            }
            startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun ensureNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        val statusChannel = NotificationChannel(
            CHANNEL_STATUS_ID,
            "Vigilancia activa GuardianPocket",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Mantiene activos los sensores anti-carterista con pantalla apagada."
            setShowBadge(false)
        }
        manager.createNotificationChannel(statusChannel)

        val alertChannel = NotificationChannel(
            CHANNEL_ALERT_ID,
            "Alertas anti-carterista",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Notificaciones urgentes al detectar extracción del teléfono."
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            enableVibration(true)
        }
        manager.createNotificationChannel(alertChannel)
    }

    private fun promoteToForeground(urgent: Boolean, title: String, content: String) {
        val notification = buildNotification(urgent, title, content)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun updateForegroundNotification(urgent: Boolean, title: String, content: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        manager.notify(NOTIFICATION_ID, buildNotification(urgent, title, content))
    }

    private fun buildNotification(urgent: Boolean, title: String, content: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP,
            )
            if (urgent) {
                putExtra(EXTRA_WAKE_FOR_ALERT, true)
            }
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getActivity(this, if (urgent) 2 else 1, openIntent, pendingFlags)

        val channelId = if (urgent) CHANNEL_ALERT_ID else CHANNEL_STATUS_ID
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(content)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(!urgent)

        if (urgent) {
            builder
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setFullScreenIntent(pendingIntent, true)
        }

        return builder.build()
    }

    private fun cancelCountdownRunnables() {
        armingRunnable?.let { mainHandler.removeCallbacks(it) }
        armingRunnable = null
        graceRunnable?.let { mainHandler.removeCallbacks(it) }
        graceRunnable = null
    }

    private fun cancelAllRunnables() {
        cancelCountdownRunnables()
        proximityFallbackRunnable?.let { mainHandler.removeCallbacks(it) }
        proximityFallbackRunnable = null
        flashStrobeRunnable?.let { mainHandler.removeCallbacks(it) }
        flashStrobeRunnable = null
        vibrationRunnable?.let { mainHandler.removeCallbacks(it) }
        vibrationRunnable = null
    }

    private fun resolveDeviceLabel(): String {
        val manufacturer = Build.MANUFACTURER?.trim().orEmpty()
        val model = Build.MODEL?.trim().orEmpty()
        val label = if (model.lowercase().startsWith(manufacturer.lowercase())) {
            model
        } else {
            "$manufacturer $model".trim()
        }
        return label.ifEmpty { "Android" }
    }

    private fun emitStateSnapshot(force: Boolean) {
        val now = System.currentTimeMillis()
        if (!force && now - lastEmitAtMs < 180L) {
            return
        }
        lastEmitAtMs = now
        val snapshot = mapOf<String, Any?>(
            "status" to status,
            "detectionMode" to detectionMode,
            "armingSecondsRemaining" to armingSecondsRemaining,
            "graceSecondsRemaining" to graceSecondsRemaining,
            "currentAccelerationMs2" to currentAccelerationMs2,
            "peakAccelerationMs2" to peakAccelerationMs2,
            "accelerometerAvailable" to accelerometerAvailable,
            "proximityAvailable" to proximityAvailable,
            "usingFallbackMode" to usingFallbackMode,
            "isProximityNear" to isProximityNear,
            "flashlightAvailable" to (backCameraId != null),
            "audioReady" to true,
            "lastErrorMessage" to lastErrorMessage,
            "statusNoticeMessage" to statusNoticeMessage,
            "pendingIncidents" to pendingIncidents.toList(),
        )
        latestSnapshot = snapshot
        mainHandler.post {
            stateListener?.invoke(snapshot)
        }
    }

    companion object {
        const val STATUS_DISARMED = "disarmed"
        const val STATUS_ARMING = "arming"
        const val STATUS_ARMED = "armed"
        const val STATUS_PRE_ALARM = "pre_alarm"
        const val STATUS_TRIGGERED = "triggered"

        const val ACTION_START_ARMING = "guardian_pocket.ACTION_START_ARMING"
        const val ACTION_CANCEL_ARMING = "guardian_pocket.ACTION_CANCEL_ARMING"
        const val ACTION_UPDATE_SETTINGS = "guardian_pocket.ACTION_UPDATE_SETTINGS"
        const val ACTION_TRIGGER_SOS = "guardian_pocket.ACTION_TRIGGER_SOS"
        const val ACTION_DISARM = "guardian_pocket.ACTION_DISARM"

        const val EXTRA_JERK_THRESHOLD = "jerkThresholdMs2"
        const val EXTRA_FUSION_WINDOW_MS = "fusionWindowMs"
        const val EXTRA_GRACE_SECONDS = "graceSeconds"
        const val EXTRA_FALLBACK_THRESHOLD = "fallbackThresholdMs2"
        const val EXTRA_SIREN_ENABLED = "sirenEnabled"
        const val EXTRA_FLASHLIGHT_ENABLED = "flashlightEnabled"
        const val EXTRA_VIBRATION_ENABLED = "vibrationEnabled"
        const val EXTRA_PROFILE_CODE = "profileCode"
        const val EXTRA_PROFILE_NAME = "profileName"
        const val EXTRA_WAKE_FOR_ALERT = "wakeForAlert"

        private const val NOTIFICATION_ID = 4109
        private const val CHANNEL_STATUS_ID = "guardian_guard_status"
        private const val CHANNEL_ALERT_ID = "guardian_guard_alert"

        private val pendingIncidents = CopyOnWriteArrayList<Map<String, Any?>>()

        @Volatile
        var latestSnapshot: Map<String, Any?> = mapOf(
            "status" to STATUS_DISARMED,
            "detectionMode" to "full_fusion",
            "armingSecondsRemaining" to 0,
            "graceSecondsRemaining" to 0,
            "currentAccelerationMs2" to 0.0,
            "peakAccelerationMs2" to 0.0,
            "accelerometerAvailable" to false,
            "proximityAvailable" to false,
            "usingFallbackMode" to false,
            "isProximityNear" to false,
            "flashlightAvailable" to false,
            "audioReady" to true,
            "lastErrorMessage" to null,
            "statusNoticeMessage" to null,
            "pendingIncidents" to emptyList<Map<String, Any?>>(),
        )
            private set

        @Volatile
        var stateListener: ((Map<String, Any?>) -> Unit)? = null

        fun clearPendingIncidents() {
            pendingIncidents.clear()
            latestSnapshot = latestSnapshot.toMutableMap().apply {
                put("pendingIncidents", emptyList<Map<String, Any?>>())
            }
        }
    }
}
