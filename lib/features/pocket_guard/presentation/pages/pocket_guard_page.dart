import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/guardian_app_bar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../shared/models/guard_status.dart';
import '../../../../shared/state/guardian_scope.dart';
import '../../logic/pocket_guard_controller.dart';
import '../../widgets/pin_pad_dialog.dart';
import '../../widgets/pocket_dark_overlay.dart';
import '../../widgets/sensor_telemetry_card.dart';

class PocketGuardPage extends StatefulWidget {
  const PocketGuardPage({
    super.key,
    this.controller,
  });

  final PocketGuardController? controller;

  @override
  State<PocketGuardPage> createState() => _PocketGuardPageState();
}

class _PocketGuardPageState extends State<PocketGuardPage>
    with WidgetsBindingObserver {
  PocketGuardController? _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) {
      return;
    }
    if (widget.controller != null) {
      _controller = widget.controller;
      _ownsController = false;
    } else {
      final state = GuardianScope.of(context);
      _controller = PocketGuardController(guardianState: state);
      _ownsController = true;
    }
    _controller!.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller?.syncWithBackgroundService();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller?.dispose();
    }
    super.dispose();
  }

  StatusBadgeType _badgeTypeForStatus(GuardStatus status) {
    switch (status) {
      case GuardStatus.disarmed:
        return StatusBadgeType.info;
      case GuardStatus.arming:
      case GuardStatus.preAlarm:
        return StatusBadgeType.warning;
      case GuardStatus.armed:
        return StatusBadgeType.success;
      case GuardStatus.triggered:
        return StatusBadgeType.error;
    }
  }

  Color _accentForStatus(GuardStatus status) {
    switch (status) {
      case GuardStatus.disarmed:
        return AppColors.primary;
      case GuardStatus.arming:
      case GuardStatus.preAlarm:
        return AppColors.warning;
      case GuardStatus.armed:
        return AppColors.success;
      case GuardStatus.triggered:
        return AppColors.error;
    }
  }

  IconData _iconForStatus(GuardStatus status) {
    switch (status) {
      case GuardStatus.disarmed:
        return Icons.shield_outlined;
      case GuardStatus.arming:
        return Icons.hourglass_top_rounded;
      case GuardStatus.armed:
        return Icons.verified_user_rounded;
      case GuardStatus.preAlarm:
        return Icons.notification_important_rounded;
      case GuardStatus.triggered:
        return Icons.warning_amber_rounded;
    }
  }

  String _headlineForStatus(PocketGuardController controller) {
    switch (controller.status) {
      case GuardStatus.disarmed:
        return 'Guardia desactivada';
      case GuardStatus.arming:
        return 'Guardando en bolsillo (${controller.armingSecondsRemaining} s)';
      case GuardStatus.armed:
        return 'Vigilancia activa';
      case GuardStatus.preAlarm:
        return 'Cuenta regresiva (${controller.graceSecondsRemaining} s)';
      case GuardStatus.triggered:
        return 'Alarma anti-carterista activa';
    }
  }

  String _subtitleForStatus(PocketGuardController controller) {
    switch (controller.status) {
      case GuardStatus.disarmed:
        return 'Activa el Modo Bolsillo antes de guardar el teléfono en tu bolsillo o mochila.';
      case GuardStatus.arming:
        return controller.usingFallbackMode
            ? 'Modo Solo Acelerómetro: mantén el teléfono quieto hasta finalizar el conteo.'
            : 'Coloca el teléfono dentro del bolsillo o cubre el sensor superior antes de llegar a 0.';
      case GuardStatus.armed:
        return controller.usingFallbackMode
            ? 'Monitoreando tirones bruscos por acelerómetro.'
            : 'Monitoreando tirón y extracción en ventana de ${controller.settings.fusionWindowMs} ms.';
      case GuardStatus.preAlarm:
        return 'Ingresa tu PIN de 4 dígitos para cancelar la alarma.';
      case GuardStatus.triggered:
        return 'Sirena y flash activos. Solo se detiene con el PIN correcto.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final scopeState = GuardianScope.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([controller, scopeState]),
      builder: (context, _) {
        final status = controller.status;
        final accent = _accentForStatus(status);
        final diagnosticError = scopeState.diagnostics.lastErrorMessage;

        return Scaffold(
          backgroundColor: AppColors.navy,
          appBar: GuardianAppBar(
            title: 'Guardia Activa',
            trailing: StatusBadge(
              label: status.label,
              type: _badgeTypeForStatus(status),
            ),
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.65),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Monitor de Guardia Anti-Carterista',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(color: accent, width: 2),
                            ),
                            child: Center(
                              child: status == GuardStatus.arming
                                  ? Text(
                                      '${controller.armingSecondsRemaining}',
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 36,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                  : Icon(
                                      _iconForStatus(status),
                                      size: 42,
                                      color: accent,
                                    ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _headlineForStatus(controller),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.surface,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Text(
                            _subtitleForStatus(controller),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (controller.usingFallbackMode) ...[
                      const SizedBox(height: AppSpacing.md),
                      const _InlineNoticeBanner(
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.warning,
                        backgroundColor: Color(0x29D97706),
                        message:
                            'Modo Solo Acelerómetro activo. La alerta se disparará si se supera el umbral de tirón fuerte.',
                      ),
                    ],
                    if (controller.statusNoticeMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _InlineNoticeBanner(
                        icon: Icons.info_outline_rounded,
                        color: status == GuardStatus.disarmed &&
                                controller.statusNoticeMessage!
                                    .toLowerCase()
                                    .contains('bolsillo')
                            ? AppColors.error
                            : AppColors.primarySoft,
                        backgroundColor: status == GuardStatus.disarmed &&
                                controller.statusNoticeMessage!
                                    .toLowerCase()
                                    .contains('bolsillo')
                            ? const Color(0x33DC2626)
                            : const Color(0x292563EB),
                        message: controller.statusNoticeMessage!,
                        onClose: controller.clearStatusNotice,
                      ),
                    ],
                    if (diagnosticError != null &&
                        !controller.usingFallbackMode) ...[
                      const SizedBox(height: AppSpacing.md),
                      _InlineNoticeBanner(
                        icon: Icons.error_outline_rounded,
                        color: AppColors.error,
                        backgroundColor: const Color(0x29DC2626),
                        message: diagnosticError,
                      ),
                    ],
                    if (controller.isBackgroundModeSupported &&
                        !controller.backgroundReadiness.isFullyReady &&
                        status == GuardStatus.disarmed) ...[
                      const SizedBox(height: AppSpacing.md),
                      _BackgroundReadinessCard(
                        notificationsGranted:
                            controller.backgroundReadiness.notificationsGranted,
                        ignoringBatteryOptimizations: controller
                            .backgroundReadiness
                            .ignoringBatteryOptimizations,
                        onRequestNotifications:
                            controller.requestNotificationPermission,
                        onRequestBatteryExemption:
                            controller.requestIgnoreBatteryOptimizations,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SensorTelemetryCard(
                      reading: controller.latestReading,
                      settings: controller.settings,
                      activeThresholdMs2: controller.activeThresholdMs2,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (status == GuardStatus.disarmed)
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          key: const Key('pocket_guard_arm_button'),
                          onPressed: controller.startArming,
                          icon: const Icon(Icons.shield_rounded, size: 20),
                          label: const Text('Activar Guardia'),
                        ),
                      )
                    else if (status == GuardStatus.arming)
                      SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          key: const Key('pocket_guard_cancel_arming_button'),
                          onPressed: controller.cancelArming,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.warning),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          label: const Text('Cancelar armado'),
                        ),
                      )
                    else if (status == GuardStatus.armed)
                      SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          key: const Key('pocket_guard_disarm_button'),
                          onPressed: controller.requestManualDisarm,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.success),
                          ),
                          icon: const Icon(Icons.lock_open_rounded, size: 20),
                          label: const Text('Desactivar con PIN'),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        key: const Key('pocket_guard_sos_button'),
                        onPressed: status == GuardStatus.triggered
                            ? null
                            : controller.triggerManualSos,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: AppColors.surface,
                          disabledBackgroundColor: const Color(0x55DC2626),
                        ),
                        icon: const Icon(Icons.sos_rounded, size: 20),
                        label: const Text('SOS Manual'),
                      ),
                    ),
                  ],
                ),
              ),
              if (controller.showDarkPocketOverlay)
                PocketDarkOverlay(
                  profileName: controller.settings.profile.name,
                  usingFallbackMode: controller.usingFallbackMode,
                  onUnlockRequested: controller.requestManualDisarm,
                ),
              if (controller.showPinOverlay)
                PinPadDialog(
                  status: status,
                  graceSecondsRemaining: controller.graceSecondsRemaining,
                  errorMessage: controller.pinErrorMessage,
                  allowCancel:
                      status == GuardStatus.armed &&
                      controller.manualPinPromptOpen,
                  onSubmitPin: controller.submitPin,
                  onCancel: controller.cancelManualDisarm,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _InlineNoticeBanner extends StatelessWidget {
  const _InlineNoticeBanner({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.message,
    this.onClose,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.surface,
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onClose != null)
            IconButton(
              onPressed: onClose,
              iconSize: 18,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              color: const Color(0xFFCBD5E1),
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}

class _BackgroundReadinessCard extends StatelessWidget {
  const _BackgroundReadinessCard({
    required this.notificationsGranted,
    required this.ignoringBatteryOptimizations,
    required this.onRequestNotifications,
    required this.onRequestBatteryExemption,
  });

  final bool notificationsGranted;
  final bool ignoringBatteryOptimizations;
  final VoidCallback onRequestNotifications;
  final VoidCallback onRequestBatteryExemption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.phonelink_lock_rounded,
                color: AppColors.primarySoft,
                size: 18,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Protección con pantalla apagada',
                  style: TextStyle(
                    color: AppColors.surface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Habilita notificaciones y desactiva ahorro de batería para que la guardia no se detenga al bloquear el teléfono.',
            style: TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (!notificationsGranted)
                OutlinedButton(
                  onPressed: onRequestNotifications,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: const Text('Permitir notificaciones'),
                ),
              if (!ignoringBatteryOptimizations)
                OutlinedButton(
                  onPressed: onRequestBatteryExemption,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: const Text('Optimizar segundo plano'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
