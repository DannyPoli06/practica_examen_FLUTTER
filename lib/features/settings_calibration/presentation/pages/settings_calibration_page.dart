import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/alert_settings.dart';
import '../../../../shared/models/sensitivity_profile.dart';
import '../../../../shared/state/guardian_scope.dart';
import '../../widgets/actuators_settings_card.dart';
import '../../widgets/change_pin_sheet.dart';
import '../../widgets/sensitivity_selector_card.dart';
import '../../widgets/sensor_diagnostics_card.dart';

class SettingsCalibrationPage extends StatefulWidget {
  const SettingsCalibrationPage({super.key});

  @override
  State<SettingsCalibrationPage> createState() =>
      _SettingsCalibrationPageState();
}

class _SettingsCalibrationPageState extends State<SettingsCalibrationPage> {
  AlertSettings? _draftSettings;
  bool _hasUnsavedCalibration = false;

  AlertSettings _effectiveSettings(GuardianState state) {
    return _hasUnsavedCalibration && _draftSettings != null
        ? _draftSettings!
        : state.settings;
  }

  void _updateCalibrationDraft(
    GuardianState state,
    AlertSettings Function(AlertSettings current) transform,
  ) {
    final current = _effectiveSettings(state);
    final customProfile = state.profiles.firstWhere(
      (item) => item.code == SensitivityProfile.custom.code,
      orElse: () => SensitivityProfile.custom,
    );
    setState(() {
      _draftSettings = transform(current).copyWith(profile: customProfile);
      _hasUnsavedCalibration = true;
    });
  }

  Future<void> _saveCalibration(GuardianState state) async {
    final draft = _draftSettings;
    if (draft == null) return;
    try {
      await state.updateSettings(draft);
      if (!mounted) return;
      setState(() {
        _hasUnsavedCalibration = false;
        _draftSettings = null;
      });
      _showFeedback('Calibración guardada en Supabase.');
    } catch (_) {
      if (!mounted) return;
      _showFeedback('No se pudo guardar la calibración.');
    }
  }

  Future<void> _selectProfile(
    GuardianState state,
    SensitivityProfile profile,
  ) async {
    try {
      await state.selectProfile(profile);
      if (!mounted) return;
      setState(() {
        _hasUnsavedCalibration = false;
        _draftSettings = null;
      });
      _showFeedback('Perfil "${profile.name}" aplicado.');
    } catch (_) {
      if (!mounted) return;
      _showFeedback('No se pudo actualizar el perfil en Supabase.');
    }
  }

  Future<void> _updateSwitch(
    GuardianState state,
    AlertSettings Function(AlertSettings current) transform,
  ) async {
    try {
      await state.updateSettings(transform(state.settings));
    } catch (_) {
      if (!mounted) return;
      _showFeedback('No se pudo guardar el ajuste en Supabase.');
    }
  }

  Future<void> _openPinSheet() async {
    final changed = await ChangePinSheet.show(context);
    if (changed == true && mounted) {
      _showFeedback('PIN de seguridad actualizado en Supabase.');
    }
  }

  Future<void> _confirmReset(GuardianState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Restablecer calibración'),
          content: const Text(
            'Se restaurarán los valores recomendados de Transporte lleno y actuadores activos. Tu PIN actual se mantendrá.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Restablecer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await state.resetDefaults();
      if (!mounted) return;
      setState(() {
        _hasUnsavedCalibration = false;
        _draftSettings = null;
      });
      _showFeedback('Configuración restaurada a valores por defecto.');
    } catch (_) {
      if (!mounted) return;
      _showFeedback('No se pudo restablecer la configuración.');
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = GuardianScope.of(context);
    final effective = _effectiveSettings(state);

    return Scaffold(
      appBar: GuardianAppBar(
        title: 'Configuración y Calibración',
        trailing: StatusBadge(
          label: state.isSavingSettings ? 'Guardando' : effective.profile.name,
          type: state.isSavingSettings
              ? StatusBadgeType.warning
              : StatusBadgeType.info,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (state.syncError != null) ...[
            ErrorBanner(
              message: state.syncError!,
              isWarning: true,
              onRetry: state.initialize,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          SensitivitySelectorCard(
            profiles: state.profiles,
            settings: effective,
            onSelectProfile: (profile) => _selectProfile(state, profile),
            onChangeJerkThreshold: (value) => _updateCalibrationDraft(
              state,
              (current) => current.copyWith(jerkThresholdMs2: value),
            ),
            onChangeFusionWindow: (value) => _updateCalibrationDraft(
              state,
              (current) => current.copyWith(fusionWindowMs: value),
            ),
            onChangeGraceSeconds: (value) => _updateCalibrationDraft(
              state,
              (current) => current.copyWith(graceSeconds: value),
            ),
            onChangeFallbackThreshold: (value) => _updateCalibrationDraft(
              state,
              (current) => current.copyWith(fallbackThresholdMs2: value),
            ),
          ),
          if (_hasUnsavedCalibration) ...[
            const SizedBox(height: AppSpacing.sm),
            ElevatedButton.icon(
              onPressed:
                  state.isSavingSettings ? null : () => _saveCalibration(state),
              icon: const Icon(Icons.save_outlined),
              label: Text(
                state.isSavingSettings
                    ? 'Guardando calibración...'
                    : 'Guardar calibración personalizada',
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Seguridad de acceso (PIN)',
                    subtitle:
                        'Código de 4 dígitos requerido para cancelar pre-alertas y apagar la sirena.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Expanded(
                        child: Text(
                          'PIN configurado: ••••',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _openPinSheet,
                        child: const Text('Cambiar PIN'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ActuatorsSettingsCard(
            settings: state.settings,
            onToggleSiren: (value) => _updateSwitch(
              state,
              (current) => current.copyWith(sirenEnabled: value),
            ),
            onToggleFlashlight: (value) => _updateSwitch(
              state,
              (current) => current.copyWith(flashlightEnabled: value),
            ),
            onToggleVibration: (value) => _updateSwitch(
              state,
              (current) => current.copyWith(vibrationEnabled: value),
            ),
            onToggleDarkPocketScreen: (value) => _updateSwitch(
              state,
              (current) => current.copyWith(darkPocketScreenEnabled: value),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SensorDiagnosticsCard(
            diagnostics: state.diagnostics,
            isRunningDiagnostic: state.isRunningDiagnostic,
            onRunDiagnostic: () async {
              final result = await state.runSensorDiagnostic();
              if (!mounted) return;
              _showFeedback(
                result.lastErrorMessage ??
                    'Diagnóstico de sensores completado correctamente.',
              );
            },
            onTestSiren: () async {
              final result = await state.runSirenTest();
              if (!mounted) return;
              _showFeedback(result);
            },
            onTestFlashlight: () async {
              final result = await state.runFlashlightTest();
              if (!mounted) return;
              _showFeedback(result);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed:
                state.isSavingSettings ? null : () => _confirmReset(state),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Restablecer valores recomendados'),
          ),
        ],
      ),
    );
  }
}
