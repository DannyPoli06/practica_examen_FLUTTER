import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/alert_settings.dart';
import '../models/guard_status.dart';
import '../models/security_incident.dart';
import '../models/sensitivity_profile.dart';
import 'supabase_config.dart';

abstract class GuardianRepository {
  Future<List<SensitivityProfile>> fetchProfiles();
  Future<AlertSettings> fetchSettings({
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  });
  Future<AlertSettings> saveSettings(
    AlertSettings settings, {
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  });
  Future<List<SecurityIncident>> fetchIncidents();
  Future<SecurityIncident> createIncident(SecurityIncident incident);
  Future<SecurityIncident> updateIncident(
    String incidentId, {
    IncidentOutcome? outcome,
    String? notes,
  });
  Future<void> deleteIncident(String incidentId);
  Future<void> clearIncidents();
  void dispose();
}

class SupabaseGuardianRepository implements GuardianRepository {
  SupabaseGuardianRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const _incidentSelect = '*,sensitivity_profiles(name)';
  static const _timeout = Duration(seconds: 12);

  Map<String, String> _headers([Map<String, String>? extra]) => {
        'apikey': SupabaseConfig.anonKey,
        'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
        'Content-Type': 'application/json',
        ...?extra,
      };

  Uri _tableUri(String table, [String query = '']) =>
      Uri.parse('${SupabaseConfig.url}/rest/v1/$table$query');

  dynamic _parseResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error Supabase (${response.statusCode}): ${response.body}',
      );
    }
    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  @override
  Future<List<SensitivityProfile>> fetchProfiles() async {
    final res = await _client
        .get(
          _tableUri(
            SupabaseConfig.profilesTable,
            '?select=*&order=sort_order.asc',
          ),
          headers: _headers(),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    if (rows.isEmpty) {
      return SensitivityProfile.defaults;
    }
    return rows
        .map(
          (row) => SensitivityProfile.fromSupabaseJson(
            row as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  @override
  Future<AlertSettings> fetchSettings({
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  }) async {
    final res = await _client
        .get(
          _tableUri(SupabaseConfig.settingsTable, '?id=eq.default&select=*'),
          headers: _headers(),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    if (rows.isEmpty) {
      return AlertSettings.defaults;
    }
    return AlertSettings.fromSupabaseJson(
      rows.first as Map<String, dynamic>,
      profiles: profiles,
    );
  }

  @override
  Future<AlertSettings> saveSettings(
    AlertSettings settings, {
    List<SensitivityProfile> profiles = SensitivityProfile.defaults,
  }) async {
    final res = await _client
        .post(
          _tableUri(SupabaseConfig.settingsTable, '?on_conflict=id&select=*'),
          headers: _headers(const {
            'Prefer': 'resolution=merge-duplicates,return=representation',
          }),
          body: jsonEncode(settings.toSupabaseJson()),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    if (rows.isEmpty) {
      return settings;
    }
    return AlertSettings.fromSupabaseJson(
      rows.first as Map<String, dynamic>,
      profiles: profiles,
    );
  }

  @override
  Future<List<SecurityIncident>> fetchIncidents() async {
    final res = await _client
        .get(
          _tableUri(
            SupabaseConfig.incidentsTable,
            '?select=$_incidentSelect&order=occurred_at.desc',
          ),
          headers: _headers(),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    return rows
        .map(
          (row) => SecurityIncident.fromSupabaseJson(
            row as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  @override
  Future<SecurityIncident> createIncident(SecurityIncident incident) async {
    final res = await _client
        .post(
          _tableUri(SupabaseConfig.incidentsTable, '?select=$_incidentSelect'),
          headers: _headers(const {'Prefer': 'return=representation'}),
          body: jsonEncode(incident.toSupabaseJson()),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    if (rows.isEmpty) {
      throw Exception('Supabase no devolvió el incidente registrado.');
    }
    return SecurityIncident.fromSupabaseJson(
      rows.first as Map<String, dynamic>,
    );
  }

  @override
  Future<SecurityIncident> updateIncident(
    String incidentId, {
    IncidentOutcome? outcome,
    String? notes,
  }) async {
    final payload = <String, dynamic>{};
    if (outcome != null) {
      payload['outcome'] = outcome.code;
    }
    if (notes != null) {
      payload['notes'] = notes.trim();
    }

    final res = await _client
        .patch(
          _tableUri(
            SupabaseConfig.incidentsTable,
            '?id=eq.$incidentId&select=$_incidentSelect',
          ),
          headers: _headers(const {'Prefer': 'return=representation'}),
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    final rows = _parseResponse(res) as List<dynamic>;
    if (rows.isEmpty) {
      throw Exception('No se encontró el incidente para actualizar.');
    }
    return SecurityIncident.fromSupabaseJson(
      rows.first as Map<String, dynamic>,
    );
  }

  @override
  Future<void> deleteIncident(String incidentId) async {
    final res = await _client
        .delete(
          _tableUri(SupabaseConfig.incidentsTable, '?id=eq.$incidentId'),
          headers: _headers(),
        )
        .timeout(_timeout);
    _parseResponse(res);
  }

  @override
  Future<void> clearIncidents() async {
    final res = await _client
        .delete(
          _tableUri(SupabaseConfig.incidentsTable, '?id=not.is.null'),
          headers: _headers(),
        )
        .timeout(_timeout);
    _parseResponse(res);
  }

  @override
  void dispose() => _client.close();
}
