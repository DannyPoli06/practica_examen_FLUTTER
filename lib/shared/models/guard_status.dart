enum GuardStatus {
  disarmed('disarmed', 'Desarmado'),
  arming('arming', 'Preparando'),
  armed('armed', 'Vigilancia activa'),
  preAlarm('pre_alarm', 'Cuenta regresiva'),
  triggered('triggered', 'Alarma activa');

  const GuardStatus(this.code, this.label);

  final String code;
  final String label;

  static GuardStatus fromCode(String? code) {
    return GuardStatus.values.firstWhere(
      (value) => value.code == code,
      orElse: () => GuardStatus.disarmed,
    );
  }
}

enum IncidentOutcome {
  alarmTriggered('alarm_triggered', 'Alarma disparada'),
  falseAlarmCancelled('false_alarm_cancelled', 'Falsa alarma'),
  manualSos('manual_sos', 'SOS manual');

  const IncidentOutcome(this.code, this.label);

  final String code;
  final String label;

  static IncidentOutcome fromCode(String? code) {
    return IncidentOutcome.values.firstWhere(
      (value) => value.code == code,
      orElse: () => IncidentOutcome.alarmTriggered,
    );
  }
}

enum DetectionMode {
  fullFusion('full_fusion', 'Fusión completa'),
  accelerometerFallback('accelerometer_fallback', 'Solo acelerómetro'),
  manualSos('manual_sos', 'Activación manual');

  const DetectionMode(this.code, this.label);

  final String code;
  final String label;

  static DetectionMode fromCode(String? code) {
    return DetectionMode.values.firstWhere(
      (value) => value.code == code,
      orElse: () => DetectionMode.fullFusion,
    );
  }
}
