import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/models/guard_status.dart';

class PinPadDialog extends StatefulWidget {
  const PinPadDialog({
    super.key,
    required this.status,
    required this.graceSecondsRemaining,
    required this.errorMessage,
    required this.allowCancel,
    required this.onSubmitPin,
    this.onCancel,
  });

  final GuardStatus status;
  final int graceSecondsRemaining;
  final String? errorMessage;
  final bool allowCancel;
  final Future<bool> Function(String pin) onSubmitPin;
  final VoidCallback? onCancel;

  @override
  State<PinPadDialog> createState() => _PinPadDialogState();
}

class _PinPadDialogState extends State<PinPadDialog> {
  String _enteredPin = '';
  bool _submitting = false;

  Future<void> _onDigitPressed(String digit) async {
    if (_submitting || _enteredPin.length >= 4) {
      return;
    }
    setState(() {
      _enteredPin += digit;
    });
    if (_enteredPin.length == 4) {
      await _submit();
    }
  }

  void _onBackspace() {
    if (_submitting || _enteredPin.isEmpty) {
      return;
    }
    setState(() {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  void _onClear() {
    if (_submitting || _enteredPin.isEmpty) {
      return;
    }
    setState(() {
      _enteredPin = '';
    });
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
    });
    final valid = await widget.onSubmitPin(_enteredPin);
    if (!mounted) {
      return;
    }
    setState(() {
      _submitting = false;
      if (!valid) {
        _enteredPin = '';
      }
    });
  }

  Color get _accentColor {
    switch (widget.status) {
      case GuardStatus.triggered:
        return AppColors.error;
      case GuardStatus.preAlarm:
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  String get _title {
    switch (widget.status) {
      case GuardStatus.triggered:
        return 'ALARMA ACTIVA';
      case GuardStatus.preAlarm:
        return 'Ingresa tu PIN';
      default:
        return 'Desactivar Guardia';
    }
  }

  String get _subtitle {
    switch (widget.status) {
      case GuardStatus.triggered:
        return 'Ingresa el PIN de 4 dígitos para silenciar la sirena y el flash LED.';
      case GuardStatus.preAlarm:
        return 'Extracción detectada. Tienes ${widget.graceSecondsRemaining} s antes de disparar la alarma.';
      default:
        return 'Confirma tu PIN de 4 dígitos para salir del Modo Bolsillo.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xEB0F172A),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(color: _accentColor, width: 1.8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.status == GuardStatus.preAlarm)
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.warning,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.graceSecondsRemaining}s',
                              style: const TextStyle(
                                color: AppColors.warning,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: widget.status == GuardStatus.triggered
                                ? AppColors.errorSoft
                                : AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            widget.status == GuardStatus.triggered
                                ? Icons.warning_amber_rounded
                                : Icons.lock_outline_rounded,
                            color: _accentColor,
                            size: 28,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.surface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (index) {
                          final filled = index < _enteredPin.length;
                          return Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled ? _accentColor : Colors.transparent,
                              border: Border.all(
                                color: filled
                                    ? _accentColor
                                    : const Color(0xFF64748B),
                                width: 2,
                              ),
                            ),
                          );
                        }),
                      ),
                      if (widget.errorMessage != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          widget.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _buildKeypadRow(['1', '2', '3']),
                      const SizedBox(height: AppSpacing.sm),
                      _buildKeypadRow(['4', '5', '6']),
                      const SizedBox(height: AppSpacing.sm),
                      _buildKeypadRow(['7', '8', '9']),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionKey(
                              key: const Key('pin_key_clear'),
                              label: 'Borrar',
                              onTap: _onClear,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _DigitKey(
                              key: const Key('pin_key_0'),
                              digit: '0',
                              onTap: () => _onDigitPressed('0'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _IconKey(
                              key: const Key('pin_key_backspace'),
                              icon: Icons.backspace_outlined,
                              onTap: _onBackspace,
                            ),
                          ),
                        ],
                      ),
                      if (widget.allowCancel && widget.onCancel != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: widget.onCancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.surface,
                              side: const BorderSide(color: Color(0xFF475569)),
                            ),
                            child: const Text('Cancelar'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _DigitKey(
              key: Key('pin_key_${digits[i]}'),
              digit: digits[i],
              onTap: () => _onDigitPressed(digits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({super.key, required this.digit, required this.onTap});

  final String digit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Material(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(
                color: AppColors.surface,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Material(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Material(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Center(
            child: Icon(icon, color: AppColors.surface, size: 22),
          ),
        ),
      ),
    );
  }
}
