import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicion_visualizacion_viniles_ar/features/pocket_guard/services/sensor_fusion_service.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  group('EmaHighPassFilter', () {
    test('descuenta la gravedad en reposo sin pico inicial falso', () {
      final filter = EmaHighPassFilter();

      final first = filter.filter(0.0, 9.81, 0.0);
      final second = filter.filter(0.0, 9.81, 0.0);
      final third = filter.filter(0.0, 9.81, 0.0);

      expect(first, closeTo(0.0, 1e-6));
      expect(second, closeTo(0.0, 1e-6));
      expect(third, closeTo(0.0, 1e-6));
    });

    test('detecta aceleracion neta alta ante un tiron brusco', () {
      final filter = EmaHighPassFilter();
      filter.filter(0.0, 9.81, 0.0);
      filter.filter(0.0, 9.81, 0.0);

      final jerk = filter.filter(16.0, 9.81, 4.0);
      expect(jerk, greaterThan(12.0));
    });
  });

  group('DeviceSensorFusionService', () {
    test('activa fallback automatico si proximidad no responde', () async {
      final accelController = StreamController<AccelerometerEvent>.broadcast();
      final proxController = StreamController<int>.broadcast();
      final service = DeviceSensorFusionService(
        accelerometerStream: accelController.stream,
        proximityStream: proxController.stream,
        fallbackTimeout: const Duration(milliseconds: 60),
      );

      await service.start();
      accelController.add(AccelerometerEvent(0, 9.81, 0, DateTime.now()));
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(service.latestReading.accelerometerAvailable, isTrue);
      expect(service.latestReading.proximityAvailable, isFalse);
      expect(service.latestReading.usingFallbackMode, isTrue);

      proxController.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.latestReading.proximityAvailable, isTrue);
      expect(service.latestReading.isProximityNear, isTrue);
      expect(service.latestReading.usingFallbackMode, isFalse);

      service.dispose();
      await accelController.close();
      await proxController.close();
    });
  });
}
