import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/guard_status.dart';
import '../../../../shared/models/security_incident.dart';
import '../../../../shared/state/guardian_scope.dart';
import '../../widgets/incident_card.dart';

class IncidentDetailPage extends StatefulWidget {
  const IncidentDetailPage({
    super.key,
    required this.incident,
  });

  final SecurityIncident incident;

  @override
  State<IncidentDetailPage> createState() => _IncidentDetailPageState();
}

class _IncidentDetailPageState extends State<IncidentDetailPage> {
  late SecurityIncident _incident;
  late IncidentOutcome _selectedOutcome;
  late final TextEditingController _notesController;

  bool _isSaving = false;
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _incident = widget.incident;
    _selectedOutcome = widget.incident.outcome;
    _notesController = TextEditingController(text: widget.incident.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final currentNotes = (_incident.notes ?? '').trim();
    final editedNotes = _notesController.text.trim();
    return _selectedOutcome != _incident.outcome || currentNotes != editedNotes;
  }

  Future<void> _saveChanges() async {
    if (_isSaving || !_hasChanges) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final state = GuardianScope.of(context);
      final updated = await state.updateIncident(
        _incident.id,
        outcome: _selectedOutcome,
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _incident = updated;
        _selectedOutcome = updated.outcome;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Incidente actualizado en Supabase.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'No se pudieron guardar los cambios. Verifica tu conexión.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar incidente'),
          content: const Text(
            'Este registro se eliminará permanentemente del historial en Supabase.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      await GuardianScope.of(context).deleteIncident(_incident.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorMessage = 'No se pudo eliminar el incidente en Supabase.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gravityRatio = _incident.peakAccelerationMs2 / 9.81;

    return Scaffold(
      appBar: GuardianAppBar(
        title: 'Detalle de incidente',
        trailing: StatusBadge.fromIncidentOutcome(_incident.outcome),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) ...[
              ErrorBanner(message: _errorMessage!),
              const SizedBox(height: AppSpacing.md),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Telemetría registrada',
                      subtitle:
                          'Datos capturados al dispararse o cancelarse la alerta.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.sm),
                    KeyValueRow(
                      label: 'Fecha y hora',
                      value: IncidentCard.formatDateTime(_incident.occurredAt),
                    ),
                    KeyValueRow(
                      label: 'Perfil activo',
                      value: _incident.displayProfileName,
                    ),
                    KeyValueRow(
                      label: 'Modo de detección',
                      value: _incident.detectionMode.label,
                    ),
                    KeyValueRow(
                      label: 'Dispositivo',
                      value: (_incident.deviceLabel?.trim().isNotEmpty ?? false)
                          ? _incident.deviceLabel!.trim()
                          : 'No especificado',
                    ),
                    KeyValueRow(
                      label: 'Aceleración pico',
                      value:
                          '${_incident.peakAccelerationMs2.toStringAsFixed(2)} m/s² (${gravityRatio.toStringAsFixed(2)} G)',
                      highlight: true,
                      valueColor: _incident.outcome ==
                              IncidentOutcome.alarmTriggered
                          ? AppColors.error
                          : AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Clasificación y notas',
                      subtitle:
                          'Reclasifica falsas alarmas o añade observaciones del evento.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: IncidentOutcome.values.map((outcome) {
                        final selected = _selectedOutcome == outcome;
                        return ChoiceChip(
                          label: Text(outcome.label),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedOutcome = outcome);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _notesController,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Observaciones del incidente',
                        hintText:
                            'Ej. Sucedió al bajar del bus o se activó por movimiento brusco.',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            (_hasChanges && !_isSaving) ? _saveChanges : null,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.surface,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isSaving ? 'Guardando...' : 'Guardar cambios',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: _isDeleting ? null : _confirmDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              icon: _isDeleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline_rounded),
              label: Text(
                _isDeleting ? 'Eliminando...' : 'Eliminar registro',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
