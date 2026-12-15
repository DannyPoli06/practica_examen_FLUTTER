import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:torch_light/torch_light.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

abstract class AlertActuatorService {
  bool get audioReady;
  bool get flashlightAvailable;
  String? get lastErrorMessage;

  Future<void> initialize();
  Future<bool> checkFlashlightAvailability();
  Future<void> startSiren();
  Future<void> stopSiren();
  Future<String> testSiren();
  Future<void> startFlashStrobe();
  Future<void> stopFlashStrobe();
  Future<String> testFlashlight();
  Future<void> triggerVibrationPulse({int durationMs = 350});
  Future<void> enableWakelock();
  Future<void> disableWakelock();
  Future<void> stopAllAlerts();
  Future<void> dispose();
}

class DeviceAlertActuatorService implements AlertActuatorService {
  DeviceAlertActuatorService({
    AudioPlayer? audioPlayer,
    MethodChannel? deviceChannel,
  }) : _audioPlayer = audioPlayer ?? AudioPlayer(),
       _deviceChannel =
           deviceChannel ?? const MethodChannel('guardian_pocket/device');

  //static const String _sirenAsset = 'audio/siren.wav'; sonido 1 de prueba
  static const String _sirenAsset = 'audio/alerta_sonido.mp3'; //sonido de youtube


  final AudioPlayer _audioPlayer;
  final MethodChannel _deviceChannel;

  bool _audioReady = false;
  bool _flashlightAvailable = false;
  String? _lastErrorMessage;
  Timer? _flashStrobeTimer;
  bool _torchOn = false;
  bool _sirenPlaying = false;
  bool _disposed = false;

  @override
  bool get audioReady => _audioReady;

  @override
  bool get flashlightAvailable => _flashlightAvailable;

  @override
  String? get lastErrorMessage => _lastErrorMessage;

  @override
  Future<void> initialize() async {
    if (kIsWeb || !Platform.isAndroid) {
      return;
    }
    await _configureAlarmAudioContext();
    await checkFlashlightAvailability();
  }

  @override
  Future<bool> checkFlashlightAvailability() async {
    if (kIsWeb || !Platform.isAndroid) {
      _flashlightAvailable = false;
      return false;
    }
    try {
      final available = await TorchLight.isTorchAvailable();
      _flashlightAvailable = available;
      return available;
    } catch (error) {
      _flashlightAvailable = false;
      _lastErrorMessage = 'Flash LED no disponible: $error';
      return false;
    }
  }

  @override
  Future<void> startSiren() async {
    if (_disposed) {
      return;
    }
    try {
      await _configureAlarmAudioContext();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop); //hace que sea un bucle
      await _audioPlayer.setVolume(1.0); // volumen 
      await _audioPlayer.play(AssetSource(_sirenAsset)); //aqui recien empieza a usar el audio
      _sirenPlaying = true;
      _audioReady = true;
    } catch (error) {
      _sirenPlaying = false;
      _audioReady = false;
      _lastErrorMessage = 'No se pudo reproducir la sirena: $error';
    }
  }

  @override
  Future<void> stopSiren() async {
    _sirenPlaying = false;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<String> testSiren() async {
    try {
      await _configureAlarmAudioContext();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(AssetSource(_sirenAsset));
      _audioReady = true;
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      if (!_sirenPlaying && !_disposed) {
        await _audioPlayer.stop();
      }
      return 'Sirena verificada correctamente en canal de alarma.';
    } catch (error) {
      _audioReady = false;
      _lastErrorMessage = 'Error al probar sirena: $error';
      return _lastErrorMessage!;
    }
  }

  @override
  Future<void> startFlashStrobe() async {
    if (_disposed) {
      return;
    }
    await stopFlashStrobe();
    final available = await checkFlashlightAvailability();
    if (!available) {
      _lastErrorMessage = 'Flash LED no disponible o sin permiso de cámara.';
      return;
    }

    await _setTorch(true);
    _flashStrobeTimer = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) async {
        if (_disposed) {
          return;
        }
        final ok = await _setTorch(!_torchOn);
        if (!ok) {
          await stopFlashStrobe();
        }
      },
    );
  }

  @override
  Future<void> stopFlashStrobe() async {
    _flashStrobeTimer?.cancel();
    _flashStrobeTimer = null;
    if (_torchOn) {
      await _setTorch(false);
    }
  }

  @override
  Future<String> testFlashlight() async {
    final available = await checkFlashlightAvailability();
    if (!available) {
      _lastErrorMessage = 'Flash LED no disponible o sin permiso de cámara.';
      return _lastErrorMessage!;
    }
    try {
      for (var i = 0; i < 2; i++) {
        final enabled = await _setTorch(true);
        if (!enabled) {
          return _lastErrorMessage ?? 'No se pudo encender el flash LED.';
        }
        await Future<void>.delayed(const Duration(milliseconds: 250));
        await _setTorch(false);
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
      return 'Flash LED verificado correctamente.';
    } catch (error) {
      _lastErrorMessage = 'Error al probar flash LED: $error';
      await _setTorch(false);
      return _lastErrorMessage!;
    }
  }

  @override
  Future<void> triggerVibrationPulse({int durationMs = 350}) async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        await _deviceChannel.invokeMethod<void>('vibrate', {
          'durationMs': durationMs,
        });
        return;
      }
      await HapticFeedback.heavyImpact();
    } catch (_) {
      try {
        await HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  @override
  Future<void> enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
  }

  @override
  Future<void> disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  @override
  Future<void> stopAllAlerts() async {
    await stopSiren();
    await stopFlashStrobe();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await stopAllAlerts();
    await disableWakelock();
    try {
      await _audioPlayer.dispose();
    } catch (_) {}
  }

  Future<void> _configureAlarmAudioContext() async { // usa el sonido de la alarma en caso de que el ladron baje el volumen
    try {
      await _audioPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
        ),
      );
      _audioReady = true;
    } catch (error) {
      _audioReady = false;
      _lastErrorMessage = 'Error al configurar canal de alarma: $error';
    }
  }

  Future<bool> _setTorch(bool enable) async {
    try {
      if (enable) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
      _torchOn = enable;
      _flashlightAvailable = true;
      return true;
    } catch (error) {
      _torchOn = false;
      _flashlightAvailable = false;
      _lastErrorMessage = 'Error al controlar flash LED: $error';
      return false;
    }
  }
}
