import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/guard_status.dart';
import '../../../../shared/models/security_incident.dart';
import '../../../../shared/state/guardian_scope.dart';
import '../../widgets/history_summary_strip.dart';
import '../../widgets/incident_card.dart';
import 'incident_detail_page.dart';

class IncidentsHistoryPage extends StatefulWidget {
  const IncidentsHistoryPage({super.key});

  @override
  State<IncidentsHistoryPage> createState() => _IncidentsHistoryPageState();
}

class _IncidentsHistoryPageState extends State<IncidentsHistoryPage> {
  final TextEditingController _searchController = TextEditingController();
  IncidentOutcome? _selectedFilter;
  bool _isClearing = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SecurityIncident> _applyFilters(List<SecurityIncident> source) {
    final query = _searchController.text.trim().toLowerCase();
    return source.where((item) {
      if (_selectedFilter != null && item.outcome != _selectedFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      final searchable = [
        item.displayProfileName,
        item.outcome.label,
        item.detectionMode.label,
        item.deviceLabel ?? '',
        item.notes ?? '',
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  Future<void> _openDetail(SecurityIncident incident) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => IncidentDetailPage(incident: incident),
      ),
    );
    if (deleted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incidente eliminado del historial.')),
      );
    }
  }

  Future<void> _confirmClearAll(GuardianState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Limpiar historial'),
          content: const Text(
            'Se eliminarán todos los incidentes guardados en Supabase. Esta acción no se puede deshacer.',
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
              child: const Text('Limpiar todo'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isClearing = true);
    try {
      await state.clearIncidents();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Historial limpiado correctamente.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo limpiar el historial en Supabase.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = GuardianScope.of(context);
    final filtered = _applyFilters(state.incidents);

    return Scaffold(
      appBar: GuardianAppBar(
        title: 'Historial de Incidentes',
        trailing: StatusBadge(
          label: '${state.totalIncidents} eventos',
          type: state.triggeredCount > 0
              ? StatusBadgeType.error
              : StatusBadgeType.info,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshIncidents,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            HistorySummaryStrip(
              totalCount: state.totalIncidents,
              triggeredCount: state.triggeredCount,
              falseAlarmCount: state.falseAlarmCount,
              maxPeakMs2: state.maxPeakAcceleration,
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.syncError != null) ...[
              ErrorBanner(
                message: state.syncError!,
                isWarning: true,
                onRetry: state.refreshIncidents,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar por perfil, dispositivo o nota...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todos'),
                    selected: _selectedFilter == null,
                    onSelected: (_) => setState(() => _selectedFilter = null),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ...IncidentOutcome.values.map((outcome) {
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(outcome.label),
                        selected: _selectedFilter == outcome,
                        onSelected: (_) {
                          setState(() => _selectedFilter = outcome);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.isLoadingData && state.incidents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              _EmptyHistoryCard(
                hasRawIncidents: state.incidents.isNotEmpty,
                onClearFilters: () {
                  _searchController.clear();
                  setState(() => _selectedFilter = null);
                },
              )
            else ...[
              for (final incident in filtered) ...[
                IncidentCard(
                  incident: incident,
                  onTap: () => _openDetail(incident),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _isClearing ? null : () => _confirmClearAll(state),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.border),
                ),
                icon: _isClearing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_sweep_outlined),
                label: Text(
                  _isClearing ? 'Limpiando...' : 'Limpiar historial',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  const _EmptyHistoryCard({
    required this.hasRawIncidents,
    required this.onClearFilters,
  });

  final bool hasRawIncidents;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(
              hasRawIncidents
                  ? Icons.filter_alt_off_outlined
                  : Icons.verified_user_outlined,
              size: 44,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              hasRawIncidents
                  ? 'Sin coincidencias para este filtro'
                  : 'Sin incidentes registrados',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              hasRawIncidents
                  ? 'Ajusta los filtros o limpia el texto de búsqueda para ver todos los eventos.'
                  : 'Cuando se dispare una alerta anti-carterista, se cancele con PIN o se active SOS, el registro aparecerá aquí sincronizado con Supabase.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (hasRawIncidents) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: onClearFilters,
                child: const Text('Limpiar filtros'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
