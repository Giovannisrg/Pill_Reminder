import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/medication_colors.dart';
import '../view_models/medication_view_model.dart';

/// Tela 2: Aba de Alarmes — configure horários, dias da semana e modo Alarme vs. Notificação.
class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({
    super.key,
    required this.viewModel,
    required this.onEditMedication,
  });

  final MedicationViewModel viewModel;
  final void Function(Medication medication) onEditMedication;

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final meds = widget.viewModel.medications;
    final nextAlarm = widget.viewModel.nextUpcomingAlarm;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Meus Alarmes',
              style: AppTheme.display(size: 24, color: p.textPrimary),
            ),
            const SizedBox(height: 2),
            Text(
              'Lembretes suaves para você não esquecer',
              style: AppTheme.body(size: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 16),

            // Next Alarm Banner
            if (nextAlarm != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surfaceGlow,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.primary.withValues(alpha: 0.45)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(21),
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: p.onPrimary,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatCountdown(nextAlarm.nextTime),
                            style: AppTheme.body(
                              size: 12,
                              weight: FontWeight.w600,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${nextAlarm.medication.name} • ${nextAlarm.medication.formattedTime}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.display(
                              size: 17,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () async {
                        if (nextAlarm.medication.ringLikeAlarm) {
                          widget.viewModel
                              .openRingingScreen(nextAlarm.medication);
                        } else {
                          await widget.viewModel
                              .sendTestNotification(nextAlarm.medication);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Notificação simples de teste enviada!',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      style: TextButton.styleFrom(
                        backgroundColor:
                            p.primary.withValues(alpha: p.tabActiveOpacity),
                        foregroundColor: p.tabActiveText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Testar',
                        style: AppTheme.body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: p.tabActiveText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            if (meds.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  'Nenhum alarme cadastrado ainda. Toque no botão + abaixo para criar o primeiro!',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 13, color: p.textSecondary),
                ),
              )
            else
              ...meds.map(
                (med) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AlarmCard(
                    medication: med,
                    onToggle: (val) =>
                        widget.viewModel.toggleAlarm(med.id, val),
                    onToggleAlarmMode: (val) =>
                        widget.viewModel.toggleAlarmMode(med.id, val),
                    onTap: () => widget.onEditMedication(med),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatCountdown(DateTime target) {
    final diff = target.difference(DateTime.now());
    if (diff.inMinutes < 1) return 'Próximo lembrete em instantes';
    if (diff.inHours < 1) return 'Próximo lembrete em ${diff.inMinutes}min';
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    if (hours >= 24) {
      final days = hours ~/ 24;
      return 'Próximo lembrete em ${days}d ${hours % 24}h';
    }
    return 'Próximo lembrete em ${hours}h ${mins}min';
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.medication,
    required this.onToggle,
    required this.onToggleAlarmMode,
    required this.onTap,
  });

  final Medication medication;
  final ValueChanged<bool> onToggle;
  final ValueChanged<bool> onToggleAlarmMode;
  final VoidCallback onTap;

  static const _dayOrder = [7, 1, 2, 3, 4, 5, 6];
  static const _dayLabels = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final mc = MedicationAccent.resolve(medication.color, p);
    final hasCustomColor = medication.color != MedicationColorId.themeDefault;
    final enabled = medication.enabled;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: enabled ? p.surface : p.surfaceDisabled,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: !enabled
                ? p.borderDisabled
                : hasCustomColor
                    ? mc.main.withValues(alpha: p.isDark ? 0.42 : 0.48)
                    : p.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (hasCustomColor) ...[
                  Container(
                    width: 4,
                    height: 44,
                    decoration: BoxDecoration(
                      color: enabled ? mc.main : p.borderDisabled,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.formattedTime,
                        style: AppTheme.display(
                          size: 28,
                          color: enabled ? p.textPrimary : p.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${medication.name} • ${medication.dosage}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: enabled ? p.textSecondary : p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: enabled,
                  onChanged: onToggle,
                  activeThumbColor: mc.onMain,
                  activeTrackColor: mc.main,
                  inactiveThumbColor: p.textMuted,
                  inactiveTrackColor: p.inactiveSwitchTrack,
                  trackOutlineColor:
                      const WidgetStatePropertyAll(Colors.transparent),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: List.generate(_dayOrder.length, (index) {
                    final weekday = _dayOrder[index];
                    final active =
                        enabled && medication.weekdays.contains(weekday);
                    return Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: active
                              ? (hasCustomColor
                                  ? mc.tintBg
                                  : p.primary
                                      .withValues(alpha: p.isDark ? 0.3 : 0.16))
                              : p.inactiveChipBg,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _dayLabels[index],
                          style: AppTheme.body(
                            size: 10,
                            weight: FontWeight.w700,
                            color: active
                                ? (hasCustomColor
                                    ? mc.tintText
                                    : p.tabActiveText)
                                : p.textMuted,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: GestureDetector(
                    onTap: enabled
                        ? () => onToggleAlarmMode(!medication.ringLikeAlarm)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: !enabled
                            ? p.inactiveChipBg
                            : medication.ringLikeAlarm
                                ? (hasCustomColor
                                    ? mc.tintBg
                                    : p.primary
                                        .withValues(alpha: p.tabActiveOpacity))
                                : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !enabled
                              ? p.borderDisabled
                              : medication.ringLikeAlarm
                                  ? mc.main.withValues(alpha: 0.55)
                                  : p.border,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              medication.ringLikeAlarm
                                  ? Icons.alarm_on_rounded
                                  : Icons.notifications_none_rounded,
                              size: 13,
                              color: !enabled
                                  ? p.textMuted
                                  : medication.ringLikeAlarm
                                      ? (hasCustomColor
                                          ? mc.tintText
                                          : p.tabActiveText)
                                      : p.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              medication.ringLikeAlarm
                                  ? 'Alarme'
                                  : 'Notificação',
                              style: AppTheme.body(
                                size: 11,
                                weight: FontWeight.w700,
                                color: !enabled
                                    ? p.textMuted
                                    : medication.ringLikeAlarm
                                        ? (hasCustomColor
                                            ? mc.tintText
                                            : p.tabActiveText)
                                        : p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
