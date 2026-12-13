import 'guard_status.dart';
import 'sensitivity_profile.dart';

class SecurityIncident {
  const SecurityIncident({
    this.id = '',
    required this.occurredAt,
    required this.peakAccelerationMs2,
    required this.profileCode,
    required this.detectionMode,
    required this.outcome,
    this.profileName,
    this.deviceLabel,
    this.notes,
  });

  final String id;
  final DateTime occurredAt;
  final double peakAccelerationMs2;
  final String profileCode;
  final String? profileName;
  final DetectionMode detectionMode;
  final IncidentOutcome outcome;
  final String? deviceLabel;
  final String? notes;

  String get displayProfileName =>
      profileName ?? SensitivityProfile.byCode(profileCode).name;

  SecurityIncident copyWith({
    String? id,
    DateTime? occurredAt,
    double? peakAccelerationMs2,
    String? profileCode,
    String? profileName,
    DetectionMode? detectionMode,
    IncidentOutcome? outcome,
    String? deviceLabel,
    String? notes,
  }) {
    return SecurityIncident(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      peakAccelerationMs2: peakAccelerationMs2 ?? this.peakAccelerationMs2,
      profileCode: profileCode ?? this.profileCode,
      profileName: profileName ?? this.profileName,
      detectionMode: detectionMode ?? this.detectionMode,
      outcome: outcome ?? this.outcome,
      deviceLabel: deviceLabel ?? this.deviceLabel,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'occurred_at': occurredAt.toUtc().toIso8601String(),
      'peak_acceleration_ms2': peakAccelerationMs2,
      'profile_code': profileCode,
      'detection_mode': detectionMode.code,
      'outcome': outcome.code,
      if (deviceLabel != null && deviceLabel!.trim().isNotEmpty)
        'device_label': deviceLabel!.trim(),
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  factory SecurityIncident.fromSupabaseJson(Map<String, dynamic> json) {
    final nestedProfile = json['sensitivity_profiles'];
    String? resolvedName;
    if (nestedProfile is Map<String, dynamic>) {
      resolvedName = nestedProfile['name'] as String?;
    }

    return SecurityIncident(
      id: json['id']?.toString() ?? '',
      occurredAt:
          DateTime.tryParse(json['occurred_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      peakAccelerationMs2:
          (json['peak_acceleration_ms2'] as num?)?.toDouble() ?? 0.0,
      profileCode: json['profile_code'] as String? ?? 'crowded_transit',
      profileName: resolvedName,
      detectionMode: DetectionMode.fromCode(json['detection_mode'] as String?),
      outcome: IncidentOutcome.fromCode(json['outcome'] as String?),
      deviceLabel: json['device_label'] as String?,
      notes: json['notes'] as String?,
    );
  }
}
