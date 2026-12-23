import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/medication_colors.dart';
import '../../../core/widgets/kawaii_pill_mascot.dart';
import '../../../core/widgets/theme_picker_grid.dart';
import '../view_models/medication_view_model.dart';
import 'full_calendar_sheet.dart';

/// Tela 1: Calendário Semanal & Checklist de Remédios.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({
    super.key,
    required this.viewModel,
    required this.onEditMedication,
  });

  final MedicationViewModel viewModel;
  final void Function(Medication medication) onEditMedication;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selected = viewModel.selectedDate;
    final weekDays = viewModel.visibleWeekDays;
    final meds = viewModel.medicationsForDate(selected);
    final progress = viewModel.selectedDayProgress;
    final pct = (progress.ratio * 100).round();

    final today = DateTime.now();
    final isToday = selected.year == today.year &&
        selected.month == today.month &&
        selected.day == today.day;

    final dateLabel = selected.year == today.year
        ? _capitalize(
            DateFormat("EEEE, d 'de' MMM", 'pt_BR').format(selected),
          )
        : _capitalize(
            DateFormat("EEEE, d 'de' MMM 'de' yyyy", 'pt_BR').format(selected),
          );
    final monthLabel = _capitalize(
      DateFormat('MMMM yyyy', 'pt_BR').format(selected),
    );
    final isInCurrentWeek = weekDays.any(
      (d) =>
          d.year == today.year &&
          d.month == today.month &&
          d.day == today.day,
    );

    final greeting = viewModel.userName.isNotEmpty
        ? 'Olá, ${viewModel.userName}!'
        : 'Olá, hora de se cuidar!';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(size: 23, color: p.textPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _showProfileAndThemeSheet(context),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: p.surfaceGlow,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: p.primary.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: const Center(child: KawaiiPillMascot(size: 34)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Daily Progress Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.surfaceGlow,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.primary.withValues(alpha: 0.38)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isToday ? 'Progresso de hoje' : 'Progresso do dia',
                              style: AppTheme.display(
                                size: 16,
                                weight: FontWeight.w500,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              progress.total == 0
                                  ? 'Nenhum remédio agendado'
                                  : 'Você tomou ${progress.taken} de ${progress.total} remédios',
                              style: AppTheme.body(
                                size: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '$pct%',
                          style: AppTheme.display(size: 14, color: p.onPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress.ratio,
                      minHeight: 10,
                      backgroundColor: p.trackBg,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        p.isDark ? p.accent : p.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Weekly Calendar Header + Full Calendar Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          isInCurrentWeek ? 'Esta semana' : 'Semana escolhida',
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(
                            size: 16,
                            weight: FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (!isInCurrentWeek) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          key: const Key('week_back_to_today_button'),
                          onTap: () => viewModel.selectDate(today),
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'Hoje',
                              style: AppTheme.body(
                                size: 11,
                                weight: FontWeight.w700,
                                color: p.isDark ? p.accent : p.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Abrir calendário completo',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const Key('open_full_calendar_button'),
                      onTap: () => _showFullCalendarSheet(context),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceGlow,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: p.primary.withValues(alpha: 0.55),
                            width: 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 15,
                              color: p.isDark ? p.accent : p.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              monthLabel,
                              style: AppTheme.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: p.isDark ? p.accent : p.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 7-Day Weekly Strip
            Row(
              children: weekDays.map((day) {
                final isSelected = day.year == selected.year &&
                    day.month == selected.month &&
                    day.day == selected.day;
                final summary = viewModel.daySummaryFor(day);
                final shortDay = _shortWeekday(day.weekday);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () => viewModel.selectDate(day),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 76,
                        decoration: BoxDecoration(
                          color: isSelected ? p.primary : p.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? p.primary
                                : p.border.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              shortDay,
                              style: AppTheme.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: isSelected
                                    ? p.onPrimary.withValues(alpha: 0.85)
                                    : p.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${day.day}',
                              style: AppTheme.display(
                                size: 16,
                                color:
                                    isSelected ? p.onPrimary : p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _dotColor(p, summary, isSelected),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Medications Header
            Text(
              isToday
                  ? 'Remédios de hoje'
                  : selected.year == today.year
                      ? 'Remédios de ${DateFormat('dd/MM').format(selected)}'
                      : 'Remédios de ${DateFormat('dd/MM/yyyy').format(selected)}',
              style: AppTheme.display(
                size: 16,
                weight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            if (meds.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  children: [
                    const KawaiiPillMascot(size: 56),
                    const SizedBox(height: 10),
                    Text(
                      'Dia livre por aqui!',
                      style: AppTheme.display(size: 16, color: p.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toque no botão + para adicionar um remédio ou alarme.',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(size: 13, color: p.textSecondary),
                    ),
                  ],
                ),
              )
            else
              ...meds.map((med) {
                final status = viewModel.statusFor(med.id, selected);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MedicationChecklistCard(
                    medication: med,
                    status: status,
                    onMarkTaken: () =>
                        viewModel.markDose(med.id, selected, DoseStatus.taken),
                    onSkip: () => viewModel.markDose(
                      med.id,
                      selected,
                      DoseStatus.skipped,
                    ),
                    onReset: () => viewModel.markDose(
                      med.id,
                      selected,
                      DoseStatus.pending,
                    ),
                    onTap: () => onEditMedication(med),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Color _dotColor(AppPalette p, DaySummaryStatus summary, bool isSelected) {
    switch (summary) {
      case DaySummaryStatus.done:
        return isSelected ? p.onPrimary : p.taken;
      case DaySummaryStatus.missed:
        return p.skip;
      case DaySummaryStatus.partial:
        return isSelected ? p.onPrimary.withValues(alpha: 0.85) : p.accent;
      case DaySummaryStatus.future:
      case DaySummaryStatus.none:
        return isSelected
            ? p.onPrimary.withValues(alpha: 0.45)
            : p.border;
    }
  }

  String _shortWeekday(int weekday) {
    const names = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    return names[weekday - 1];
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  void _showFullCalendarSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FullCalendarSheet(viewModel: viewModel),
    );
  }

  void _showProfileAndThemeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProfileAndThemeSheet(viewModel: viewModel),
    );
  }
}

class _ProfileAndThemeSheet extends StatefulWidget {
  const _ProfileAndThemeSheet({required this.viewModel});

  final MedicationViewModel viewModel;

  @override
  State<_ProfileAndThemeSheet> createState() => _ProfileAndThemeSheetState();
}

class _ProfileAndThemeSheetState extends State<_ProfileAndThemeSheet> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.viewModel.userName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (ctx, _) {
        final p = widget.viewModel.palette;
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

        return Container(
          padding: EdgeInsets.fromLTRB(22, 16, 22, bottomInset + 26),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: p.border),
              left: BorderSide(color: p.border),
              right: BorderSide(color: p.border),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Perfil e Temas',
                  style: AppTheme.display(size: 22, color: p.textPrimary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Como posso te chamar?',
                    labelStyle: AppTheme.body(
                      size: 13,
                      color: p.textSecondary,
                    ),
                    filled: true,
                    fillColor: p.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Escolha o tema do app',
                  style: AppTheme.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ThemePickerGrid(
                  selectedId: widget.viewModel.themeId,
                  onSelect: (id) => widget.viewModel.setTheme(id),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.viewModel.updateUserName(_nameController.text);
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.primary,
                      foregroundColor: p.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(
                      'Concluir',
                      style: AppTheme.display(size: 15, color: p.onPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await widget.viewModel.resetApp();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: p.skip,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      'Recomeçar app do zero',
                      style: AppTheme.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: p.skip,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MedicationChecklistCard extends StatelessWidget {
  const _MedicationChecklistCard({
    required this.medication,
    required this.status,
    required this.onMarkTaken,
    required this.onSkip,
    required this.onReset,
    required this.onTap,
  });

  final Medication medication;
  final DoseStatus status;
  final VoidCallback onMarkTaken;
  final VoidCallback onSkip;
  final VoidCallback onReset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final mc = MedicationAccent.resolve(medication.color, p);
    final isPending = status == DoseStatus.pending;
    final isTaken = status == DoseStatus.taken;
    final isSkipped = status == DoseStatus.skipped;
    final hasCustomColor = medication.color != MedicationColorId.themeDefault;

    final iconBg = isSkipped
        ? p.skipBg
        : hasCustomColor
            ? mc.tintBg
            : (isTaken ? p.takenBg : mc.tintBg);
    final iconColor = isSkipped
        ? p.skip
        : hasCustomColor
            ? mc.tintText
            : (isTaken ? p.taken : mc.tintText);
    final takenBadgeBg = hasCustomColor ? mc.tintBg : p.takenBg;
    final takenBadgeFg = hasCustomColor ? mc.tintText : p.taken;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isPending ? p.surfaceAlt : p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPending
                ? mc.main.withValues(alpha: 0.65)
                : hasCustomColor
                    ? mc.main.withValues(alpha: p.isDark ? 0.35 : 0.42)
                    : p.border.withValues(alpha: 0.8),
            width: isPending ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                if (hasCustomColor) ...[
                  Container(
                    width: 4,
                    height: 38,
                    decoration: BoxDecoration(
                      color: mc.main,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _iconData(medication.icon),
                    size: 22,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        style: AppTheme.body(
                          size: 15,
                          weight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${medication.dosage} • ${medication.formattedTime}',
                        style: AppTheme.body(
                          size: 12,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isTaken)
                  GestureDetector(
                    onTap: onReset,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: takenBadgeBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: takenBadgeFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Tomado',
                            style: AppTheme.body(
                              size: 12,
                              weight: FontWeight.w700,
                              color: takenBadgeFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isSkipped)
                  GestureDetector(
                    onTap: onReset,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.skipBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Pulado',
                        style: AppTheme.body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: p.skip,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: hasCustomColor
                          ? mc.tintBg
                          : p.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      medication.formattedTime,
                      style: AppTheme.display(
                        size: 12,
                        weight: FontWeight.w500,
                        color: hasCustomColor ? mc.tintText : p.tabActiveText,
                      ),
                    ),
                  ),
              ],
            ),
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onMarkTaken,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mc.main,
                        foregroundColor: mc.onMain,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: Text(
                        'Marcar como tomado',
                        style: AppTheme.body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: mc.onMain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onSkip,
                    style: TextButton.styleFrom(
                      backgroundColor: p.skipBg,
                      foregroundColor: p.skip,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Pular',
                      style: AppTheme.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: p.skip,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconData(MedicationIconType type) {
    switch (type) {
      case MedicationIconType.sun:
        return Icons.wb_sunny_outlined;
      case MedicationIconType.heart:
        return Icons.favorite_border_rounded;
      case MedicationIconType.moon:
        return Icons.nightlight_round_outlined;
      case MedicationIconType.pill:
        return Icons.medication_outlined;
    }
  }
}
