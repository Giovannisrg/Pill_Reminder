import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/medication_view_model.dart';

/// Modal de Calendário Completo com navegação mês a mês limitada a ±3 anos.
class FullCalendarSheet extends StatefulWidget {
  const FullCalendarSheet({
    super.key,
    required this.viewModel,
    this.referenceToday,
  });

  final MedicationViewModel viewModel;

  /// Data de referência opcional (útil em testes). Quando omitida usa `DateTime.now()`.
  final DateTime? referenceToday;

  /// Limite padrão de anos para trás e para frente.
  static const int yearSpan = 3;

  @override
  State<FullCalendarSheet> createState() => _FullCalendarSheetState();
}

class _FullCalendarSheetState extends State<FullCalendarSheet> {
  late final DateTime _today;
  late final DateTime _minMonth;
  late final DateTime _maxMonth;
  late DateTime _displayedMonth;
  late DateTime _draftSelectedDate;

  @override
  void initState() {
    super.initState();
    final now = widget.referenceToday ?? DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _minMonth = DateTime(_today.year - FullCalendarSheet.yearSpan, _today.month);
    _maxMonth = DateTime(_today.year + FullCalendarSheet.yearSpan, _today.month);

    final initialSelected = widget.viewModel.selectedDate;
    final clampedSelected = _clampDate(
      DateTime(initialSelected.year, initialSelected.month, initialSelected.day),
    );
    _draftSelectedDate = clampedSelected;
    _displayedMonth = DateTime(clampedSelected.year, clampedSelected.month);
  }

  DateTime _clampDate(DateTime date) {
    final minDate = DateTime(_minMonth.year, _minMonth.month, 1);
    final maxDate = DateTime(_maxMonth.year, _maxMonth.month + 1, 0);
    if (date.isBefore(minDate)) return minDate;
    if (date.isAfter(maxDate)) return maxDate;
    return date;
  }

  bool get _canGoPrevious =>
      _displayedMonth.year > _minMonth.year ||
      (_displayedMonth.year == _minMonth.year &&
          _displayedMonth.month > _minMonth.month);

  bool get _canGoNext =>
      _displayedMonth.year < _maxMonth.year ||
      (_displayedMonth.year == _maxMonth.year &&
          _displayedMonth.month < _maxMonth.month);

  bool get _isViewingTodayMonth =>
      _displayedMonth.year == _today.year &&
      _displayedMonth.month == _today.month;

  bool get _isDraftToday => _isSameDay(_draftSelectedDate, _today);

  void _goToPreviousMonth() {
    if (!_canGoPrevious) return;
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
      );
    });
  }

  void _goToNextMonth() {
    if (!_canGoNext) return;
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + 1,
      );
    });
  }

  void _jumpToToday() {
    setState(() {
      _displayedMonth = DateTime(_today.year, _today.month);
      _draftSelectedDate = _today;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  String _shortMonthYear(DateTime dt) {
    final raw = DateFormat('MMM yyyy', 'pt_BR').format(dt).replaceAll('.', '');
    return _capitalize(raw);
  }

  String _monthSubtitle() {
    if (_isViewingTodayMonth) return 'Mês atual';
    if (!_canGoPrevious) return 'Limite mínimo (-${FullCalendarSheet.yearSpan} anos)';
    if (!_canGoNext) return 'Limite máximo (+${FullCalendarSheet.yearSpan} anos)';

    final diffMonths = (_displayedMonth.year - _today.year) * 12 +
        (_displayedMonth.month - _today.month);
    final absMonths = diffMonths.abs();
    final sign = diffMonths > 0 ? '+' : '-';

    if (absMonths % 12 == 0) {
      final years = absMonths ~/ 12;
      return '$sign$years ${years == 1 ? 'ano' : 'anos'} • Toque em um dia';
    }
    return '$sign$absMonths ${absMonths == 1 ? 'mês' : 'meses'} • Toque em um dia';
  }

  Color _partialColor(AppPalette p) =>
      p.isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

  Color? _statusDotColor(AppPalette p, DaySummaryStatus summary, bool isSelected) {
    if (summary == DaySummaryStatus.none) return null;
    if (isSelected) return p.onPrimary.withValues(alpha: 0.9);
    switch (summary) {
      case DaySummaryStatus.done:
        return p.taken;
      case DaySummaryStatus.partial:
        return _partialColor(p);
      case DaySummaryStatus.missed:
        return p.skip;
      case DaySummaryStatus.future:
        return p.textMuted.withValues(alpha: 0.65);
      case DaySummaryStatus.none:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (ctx, _) {
        final p = widget.viewModel.palette;
        final monthTitle = _capitalize(
          DateFormat('MMMM yyyy', 'pt_BR').format(_displayedMonth),
        );
        final rangeText =
            '${_shortMonthYear(_minMonth)} a ${_shortMonthYear(_maxMonth)} (±${FullCalendarSheet.yearSpan} anos)';

        final draftMeds =
            widget.viewModel.medicationsForDate(_draftSelectedDate);
        final draftTaken = draftMeds
            .where(
              (m) =>
                  widget.viewModel.statusFor(m.id, _draftSelectedDate) ==
                  DoseStatus.taken,
            )
            .length;
        final isDraftFuture = _draftSelectedDate.isAfter(_today);

        final draftDateTitle = _draftSelectedDate.year == _today.year
            ? _capitalize(
                DateFormat("EEEE, d 'de' MMMM", 'pt_BR')
                    .format(_draftSelectedDate),
              )
            : _capitalize(
                DateFormat("EEEE, d 'de' MMMM 'de' yyyy", 'pt_BR')
                    .format(_draftSelectedDate),
              );

        final draftSummaryText = _buildDraftSummaryText(
          total: draftMeds.length,
          taken: draftTaken,
          isFuture: isDraftFuture,
          isToday: _isDraftToday,
        );

        final ctaText = _draftSelectedDate.year == _today.year
            ? 'Ver remédios de ${DateFormat('dd/MM').format(_draftSelectedDate)}'
            : 'Ir para ${DateFormat('dd/MM/yyyy').format(_draftSelectedDate)}';

        final showBackToToday = !_isViewingTodayMonth || !_isDraftToday;

        return SafeArea(
          top: false,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.9,
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(color: p.border, width: 1.5),
                left: BorderSide(color: p.border, width: 1.5),
                right: BorderSide(color: p.border, width: 1.5),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Calendário Completo',
                              style: AppTheme.display(
                                size: 20,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rangeText,
                              style: AppTheme.body(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showBackToToday) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          key: const Key('full_calendar_today_button'),
                          onTap: _jumpToToday,
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: p.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: p.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.undo_rounded,
                                  size: 14,
                                  color: p.isDark ? p.accent : p.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Hoje',
                                  style: AppTheme.body(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: p.isDark ? p.accent : p.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      InkWell(
                        key: const Key('full_calendar_close_button'),
                        onTap: () => Navigator.of(ctx).pop(),
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Month Navigator Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        _MonthNavButton(
                          key: const Key('full_calendar_prev_month'),
                          icon: Icons.chevron_left_rounded,
                          enabled: _canGoPrevious,
                          palette: p,
                          tooltip: 'Mês anterior',
                          onTap: _goToPreviousMonth,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                monthTitle,
                                key: const Key('full_calendar_month_title'),
                                textAlign: TextAlign.center,
                                style: AppTheme.display(
                                  size: 16,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                _monthSubtitle(),
                                textAlign: TextAlign.center,
                                style: AppTheme.body(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: (!_canGoPrevious || !_canGoNext)
                                      ? p.textMuted
                                      : (p.isDark ? p.accent : p.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _MonthNavButton(
                          key: const Key('full_calendar_next_month'),
                          icon: Icons.chevron_right_rounded,
                          enabled: _canGoNext,
                          palette: p,
                          tooltip: 'Próximo mês',
                          onTap: _goToNextMonth,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Month Grid (also supports horizontal swipe left/right)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -250) {
                        _goToNextMonth();
                      } else if (velocity > 250) {
                        _goToPreviousMonth();
                      }
                    },
                    child: _buildMonthGrid(p),
                  ),
                  const SizedBox(height: 12),

                  // Legend
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _LegendItem(
                          color: p.taken,
                          label: 'Tomados',
                          textColor: p.textSecondary,
                        ),
                        _LegendItem(
                          color: _partialColor(p),
                          label: 'Parcial',
                          textColor: p.textSecondary,
                        ),
                        _LegendItem(
                          color: p.skip,
                          label: 'Pulado',
                          textColor: p.textSecondary,
                        ),
                        _LegendItem(
                          color: p.textMuted.withValues(alpha: 0.7),
                          label: 'Agendado',
                          textColor: p.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Selected Day Summary Footer Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    draftDateTitle,
                                    style: AppTheme.display(
                                      size: 15,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    draftSummaryText,
                                    style: AppTheme.body(
                                      size: 12,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_isDraftToday) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: p.primary.withValues(alpha: 0.18),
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
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            key: const Key('full_calendar_confirm_button'),
                            onPressed: () {
                              widget.viewModel.selectDate(_draftSelectedDate);
                              Navigator.of(ctx).pop();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.primary,
                              foregroundColor: p.onPrimary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              ctaText,
                              style: AppTheme.display(
                                size: 14.5,
                                color: p.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _buildDraftSummaryText({
    required int total,
    required int taken,
    required bool isFuture,
    required bool isToday,
  }) {
    if (total == 0) {
      return 'Nenhum remédio agendado neste dia';
    }
    final medWord = total == 1 ? 'remédio' : 'remédios';
    if (isFuture) {
      final schedWord = total == 1 ? 'agendado' : 'agendados';
      return '$total $medWord $schedWord neste dia';
    }
    final takenWord = taken == 1 ? 'tomado' : 'tomados';
    final suffix = isToday ? ' hoje' : '';
    return '$taken de $total $medWord $takenWord$suffix';
  }

  Widget _buildMonthGrid(AppPalette p) {
    const weekdayLabels = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final leadingEmpty = firstDay.weekday % 7; // Sun=7 -> 0, Mon=1 -> 1 ...
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final weekCount = totalCells ~/ 7;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Weekday header row
        Row(
          children: weekdayLabels
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: AppTheme.body(
                        size: 11,
                        weight: FontWeight.w700,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),

        // Weeks
        for (int week = 0; week < weekCount; week++) ...[
          if (week > 0) const SizedBox(height: 5),
          Row(
            children: List.generate(7, (col) {
              final dayNum = week * 7 + col - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 44));
              }

              final date = DateTime(
                _displayedMonth.year,
                _displayedMonth.month,
                dayNum,
              );
              final isSelected = _isSameDay(date, _draftSelectedDate);
              final isToday = _isSameDay(date, _today);
              final summary = widget.viewModel.daySummaryFor(date);
              final dotColor = _statusDotColor(p, summary, isSelected);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    key: Key(
                      'calendar_day_${date.year}_${date.month}_${date.day}',
                    ),
                    onTap: () => setState(() => _draftSelectedDate = date),
                    borderRadius: BorderRadius.circular(13),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? p.primary
                            : isToday
                                ? p.primary.withValues(alpha: 0.14)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(13),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: p.primary.withValues(alpha: 0.65),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: (isSelected || isToday)
                                ? AppTheme.display(
                                    size: 14,
                                    color: isSelected
                                        ? p.onPrimary
                                        : (p.isDark ? p.accent : p.primary),
                                  )
                                : AppTheme.body(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dotColor ?? Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.palette,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final AppPalette palette;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: enabled ? p.surface : p.surfaceDisabled,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: enabled ? p.border : p.borderDisabled,
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: enabled
                  ? (p.isDark ? p.textPrimary : p.primary)
                  : p.textMuted.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTheme.body(
            size: 11,
            weight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
