import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/medication_color_picker.dart';

/// Cute modal bottom sheet for creating or editing a medication & alarm.
class MedicationFormSheet extends StatefulWidget {
  const MedicationFormSheet({
    super.key,
    this.existing,
    required this.onSave,
    this.onDelete,
  });

  final Medication? existing;
  final ValueChanged<Medication> onSave;
  final VoidCallback? onDelete;

  @override
  State<MedicationFormSheet> createState() => _MedicationFormSheetState();
}

class _MedicationFormSheetState extends State<MedicationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _notesController;

  late TimeOfDay _selectedTime;
  late Set<int> _selectedWeekdays;
  late MedicationIconType _selectedIcon;
  late MedicationColorId _selectedColor;
  late bool _ringLikeAlarm;
  bool _showWeekdayError = false;

  static const _dayOrder = [7, 1, 2, 3, 4, 5, 6];
  static const _dayLabels = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    final med = widget.existing;
    _nameController = TextEditingController(text: med?.name ?? '');
    _dosageController = TextEditingController(text: med?.dosage ?? '');
    _notesController = TextEditingController(text: med?.notes ?? '');
    _selectedTime = med != null
        ? TimeOfDay(hour: med.hour, minute: med.minute)
        : const TimeOfDay(hour: 9, minute: 0);
    _selectedWeekdays =
        med != null ? Set<int>.from(med.weekdays) : {1, 2, 3, 4, 5, 6, 7};
    _selectedIcon = med?.icon ?? MedicationIconType.pill;
    _selectedColor = med?.color ?? MedicationColorId.themeDefault;
    _ringLikeAlarm = med?.ringLikeAlarm ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final p = AppPalette.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(data: AppTheme.buildTheme(p), child: child!);
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _submit() {
    final hasDays = _selectedWeekdays.isNotEmpty;
    setState(() => _showWeekdayError = !hasDays);
    if (!_formKey.currentState!.validate() || !hasDays) return;

    final existing = widget.existing;
    final med = Medication(
      id: existing?.id ?? 'med_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      notes: _notesController.text.trim(),
      hour: _selectedTime.hour,
      minute: _selectedTime.minute,
      weekdays: _selectedWeekdays.toList()..sort(),
      enabled: existing?.enabled ?? true,
      ringLikeAlarm: _ringLikeAlarm,
      icon: _selectedIcon,
      color: _selectedColor,
    );
    widget.onSave(med);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final isEditing = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(22, 14, 22, bottomInset + 26),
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
        child: Form(
          key: _formKey,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Editar Remédio' : 'Novo Remédio',
                    style: AppTheme.display(size: 22, color: p.textPrimary),
                  ),
                  if (isEditing && widget.onDelete != null)
                    IconButton(
                      onPressed: () {
                        widget.onDelete!();
                        Navigator.of(context).pop();
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: p.skip,
                      ),
                      tooltip: 'Excluir remédio',
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Time Picker Card
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceGlow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.primary.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Horário do alarme',
                            style: AppTheme.body(size: 12, color: p.accent),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                            style: AppTheme.display(
                              size: 32,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Alterar',
                          style: AppTheme.body(
                            size: 12,
                            weight: FontWeight.w700,
                            color: p.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              _buildField(
                p: p,
                controller: _nameController,
                label: 'Nome do remédio',
                hint: 'Ex: Vitamina D3, Magnésio...',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Digite o nome do remédio'
                    : null,
              ),
              const SizedBox(height: 12),

              _buildField(
                p: p,
                controller: _dosageController,
                label: 'Dosagem',
                hint: 'Ex: 1 comprimido, 2 gotas, 500 mg...',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Digite a dosagem'
                    : null,
              ),
              const SizedBox(height: 12),

              _buildField(
                p: p,
                controller: _notesController,
                label: 'Observação (opcional)',
                hint: 'Ex: Tomar com água após o café',
              ),
              const SizedBox(height: 16),

              // Icon selector
              Text(
                'Ícone',
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: MedicationIconType.values.map((iconType) {
                  final selected = _selectedIcon == iconType;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedIcon = iconType),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: selected ? p.primary : p.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? p.primary : p.border,
                          ),
                        ),
                        child: Icon(
                          _iconData(iconType),
                          color: selected
                              ? p.onPrimary
                              : (p.isDark ? p.accent : p.primary),
                          size: 22,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Color selector (independent of global theme)
              Text(
                'Cor do remédio / alarme',
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              MedicationColorPicker(
                selected: _selectedColor,
                onSelect: (c) => setState(() => _selectedColor = c),
              ),
              const SizedBox(height: 16),

              // Weekday selector
              Text(
                'Dias da semana',
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_dayOrder.length, (idx) {
                  final weekday = _dayOrder[idx];
                  final active = _selectedWeekdays.contains(weekday);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (active) {
                          _selectedWeekdays.remove(weekday);
                        } else {
                          _selectedWeekdays.add(weekday);
                          _showWeekdayError = false;
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: active ? p.primary : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? p.primary : p.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _dayLabels[idx],
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: active ? p.onPrimary : p.textMuted,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (_showWeekdayError) ...[
                const SizedBox(height: 6),
                Text(
                  'Escolha pelo menos um dia da semana.',
                  style: AppTheme.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: p.skip,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Alarm mode toggle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _ringLikeAlarm ? p.surfaceGlow : p.surfaceAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _ringLikeAlarm
                        ? p.primary.withValues(alpha: 0.5)
                        : p.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _ringLikeAlarm
                          ? Icons.alarm_on_rounded
                          : Icons.notifications_none_rounded,
                      color: _ringLikeAlarm
                          ? (p.isDark ? p.accent : p.primary)
                          : p.textMuted,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tocar igual alarme',
                            style: AppTheme.body(
                              size: 14,
                              weight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _ringLikeAlarm
                                ? 'Som contínuo + vibração até responder'
                                : 'Desativado: dispara só uma notificação simples',
                            style: AppTheme.body(
                              size: 11,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _ringLikeAlarm,
                      onChanged: (v) => setState(() => _ringLikeAlarm = v),
                      activeThumbColor: p.onPrimary,
                      activeTrackColor: p.primary,
                      inactiveThumbColor: p.textMuted,
                      inactiveTrackColor: p.inactiveSwitchTrack,
                      trackOutlineColor:
                          const WidgetStatePropertyAll(Colors.transparent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: p.onPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'Salvar alterações' : 'Salvar e agendar alarme',
                    style: AppTheme.display(size: 16, color: p.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required AppPalette p,
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: AppTheme.body(
        size: 14,
        weight: FontWeight.w600,
        color: p.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: AppTheme.body(size: 13, color: p.textSecondary),
        hintStyle: AppTheme.body(size: 13, color: p.textMuted),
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
