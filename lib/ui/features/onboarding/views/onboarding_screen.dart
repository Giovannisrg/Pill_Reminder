import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kawaii_pill_mascot.dart';
import '../../../core/widgets/medication_color_picker.dart';
import '../../../core/widgets/theme_picker_grid.dart';
import '../../medications/view_models/medication_view_model.dart';

/// 3-step first-time setup flow shown before entering the main app:
/// 1. Welcome
/// 2. User name + Theme selector + Notification/Alarm permission
/// 3. Register first medication & alarm
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.viewModel});

  final MedicationViewModel viewModel;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _step = 0;

  // Step 2 state
  final TextEditingController _userNameController = TextEditingController();
  bool _permissionAsked = false;

  // Step 3 state (first medication)
  final GlobalKey<FormState> _medFormKey = GlobalKey<FormState>();
  final TextEditingController _medNameController = TextEditingController();
  final TextEditingController _medDosageController = TextEditingController();
  final TextEditingController _medNotesController = TextEditingController();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  final Set<int> _selectedWeekdays = {1, 2, 3, 4, 5, 6, 7};
  MedicationIconType _selectedIcon = MedicationIconType.pill;
  MedicationColorId _selectedColor = MedicationColorId.themeDefault;
  bool _ringLikeAlarm = true;
  bool _isSaving = false;

  static const _dayOrder = [7, 1, 2, 3, 4, 5, 6];
  static const _dayLabels = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  void dispose() {
    _pageController.dispose();
    _userNameController.dispose();
    _medNameController.dispose();
    _medDosageController.dispose();
    _medNotesController.dispose();
    super.dispose();
  }

  void _goToStep(int index) {
    FocusScope.of(context).unfocus();
    setState(() => _step = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _requestPermissions() async {
    await widget.viewModel.requestAlarmPermissions();
    if (mounted) {
      setState(() => _permissionAsked = true);
    }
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

  Future<void> _finishWithMedication() async {
    if (!_medFormKey.currentState!.validate()) return;
    if (_selectedWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha pelo menos um dia da semana.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    if (!_permissionAsked) {
      await widget.viewModel.requestAlarmPermissions();
    }

    final firstMed = Medication(
      id: 'med_${DateTime.now().millisecondsSinceEpoch}',
      name: _medNameController.text.trim(),
      dosage: _medDosageController.text.trim(),
      notes: _medNotesController.text.trim(),
      hour: _selectedTime.hour,
      minute: _selectedTime.minute,
      weekdays: _selectedWeekdays.toList()..sort(),
      enabled: true,
      ringLikeAlarm: _ringLikeAlarm,
      icon: _selectedIcon,
      color: _selectedColor,
    );

    await widget.viewModel.completeOnboarding(
      userName: _userNameController.text,
      firstMedication: firstMed,
    );
  }

  Future<void> _skipFirstMedication() async {
    setState(() => _isSaving = true);
    if (!_permissionAsked) {
      await widget.viewModel.requestAlarmPermissions();
    }
    await widget.viewModel.completeOnboarding(
      userName: _userNameController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with Back button + Step indicators
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 20, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: _step > 0
                        ? IconButton(
                            onPressed: () => _goToStep(_step - 1),
                            icon: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: p.isDark ? p.accent : p.primary,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        final active = index == _step;
                        final done = index < _step;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 7,
                          width: active ? 28 : 10,
                          decoration: BoxDecoration(
                            color: active
                                ? p.primary
                                : done
                                    ? p.accent
                                    : p.border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),

            // Step Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildWelcomeStep(p),
                  _buildProfileThemeAndPermissionsStep(p),
                  _buildFirstMedicationStep(p),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(AppPalette p) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 156,
            height: 156,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.primary.withValues(alpha: 0.12),
              border: Border.all(color: p.primary.withValues(alpha: 0.28)),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.primary.withValues(alpha: 0.22),
              ),
              alignment: Alignment.center,
              child: const KawaiiPillMascot(size: 84),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Bem-vindo ao Pill Reminder!',
            textAlign: TextAlign.center,
            style: AppTheme.display(size: 27, color: p.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'Seu cantinho leve e fofo para acompanhar seus remédios e lembrar de cada dose no horário certo.',
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 14, color: p.textSecondary),
          ),
          const SizedBox(height: 26),
          _FeatureTile(
            icon: Icons.calendar_today_rounded,
            title: 'Calendário semanal',
            subtitle: 'Veja seus dias e marque o que já tomou em um toque.',
          ),
          const SizedBox(height: 12),
          _FeatureTile(
            icon: Icons.notifications_active_outlined,
            title: 'Alarmes que funcionam',
            subtitle:
                'Escolha entre alarme contínuo ou notificação simples nos seus horários.',
          ),
          const SizedBox(height: 12),
          _FeatureTile(
            icon: Icons.palette_outlined,
            title: 'Personalize com seu tema',
            subtitle: 'Troque as cores do app quando quiser entre 6 temas fofos.',
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _goToStep(1),
              style: ElevatedButton.styleFrom(
                backgroundColor: p.primary,
                foregroundColor: p.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: Text(
                'Começar configuração',
                style: AppTheme.display(size: 17, color: p.onPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileThemeAndPermissionsStep(AppPalette p) {
    final granted = _permissionAsked && widget.viewModel.notificationsGranted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: p.surfaceGlow,
                shape: BoxShape.circle,
                border: Border.all(color: p.primary.withValues(alpha: 0.45)),
              ),
              alignment: Alignment.center,
              child: const KawaiiPillMascot(size: 48),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              'Vamos deixar com a sua cara',
              textAlign: TextAlign.center,
              style: AppTheme.display(size: 23, color: p.textPrimary),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Escolha seu nome, o tema favorito e ative os alarmes.',
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13, color: p.textSecondary),
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Como posso te chamar?',
            style: AppTheme.body(
              size: 13,
              weight: FontWeight.w700,
              color: p.accent,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _userNameController,
            textCapitalization: TextCapitalization.words,
            style: AppTheme.body(
              size: 15,
              weight: FontWeight.w600,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Ex: Giovanni (opcional)',
              hintStyle: AppTheme.body(size: 14, color: p.textMuted),
              filled: true,
              fillColor: p.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: p.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'Escolha seu tema',
            style: AppTheme.body(
              size: 13,
              weight: FontWeight.w700,
              color: p.accent,
            ),
          ),
          const SizedBox(height: 8),
          ThemePickerGrid(
            selectedId: widget.viewModel.themeId,
            onSelect: (id) => widget.viewModel.setTheme(id),
          ),
          const SizedBox(height: 18),

          // Permissions card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surfaceGlow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: granted
                    ? p.taken.withValues(alpha: 0.5)
                    : p.primary.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: granted ? p.takenBg : p.primary,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        granted
                            ? Icons.check_rounded
                            : Icons.notifications_active_outlined,
                        color: granted ? p.taken : p.onPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            granted
                                ? 'Notificações ativadas!'
                                : 'Ativar alarmes e notificações',
                            style: AppTheme.display(
                              size: 15,
                              color: granted ? p.taken : p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Necessário para te avisar no horário exato.',
                            style: AppTheme.body(
                              size: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!granted) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _requestPermissions,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: p.surface,
                        foregroundColor: p.tabActiveText,
                        side: BorderSide(color: p.primary),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Permitir notificações e alarmes',
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: p.tabActiveText,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _goToStep(2),
              style: ElevatedButton.styleFrom(
                backgroundColor: p.primary,
                foregroundColor: p.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: Text(
                'Continuar',
                style: AppTheme.display(size: 17, color: p.onPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstMedicationStep(AppPalette p) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
      child: Form(
        key: _medFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cadastre seu primeiro remédio',
              style: AppTheme.display(size: 24, color: p.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Já vamos agendar o alarme e preparar seu calendário semanal.',
              style: AppTheme.body(size: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 18),

            // Time Picker Card
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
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

            _buildFormField(
              p: p,
              controller: _medNameController,
              label: 'Nome do remédio',
              hint: 'Ex: Vitamina D3, Magnésio, Antialérgico...',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Digite o nome do remédio'
                  : null,
            ),
            const SizedBox(height: 12),

            _buildFormField(
              p: p,
              controller: _medDosageController,
              label: 'Dosagem',
              hint: 'Ex: 1 comprimido, 10 gotas, 500 mg...',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Digite a dosagem'
                  : null,
            ),
            const SizedBox(height: 12),

            _buildFormField(
              p: p,
              controller: _medNotesController,
              label: 'Observação (opcional)',
              hint: 'Ex: Tomar com água após o café',
            ),
            const SizedBox(height: 16),

            Text(
              'Escolha um ícone',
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
            const SizedBox(height: 16),

            // Alarm mode toggle
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: _ringLikeAlarm ? p.surfaceGlow : p.surface,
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
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _finishWithMedication,
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Text(
                  _isSaving ? 'Salvando...' : 'Salvar e entrar no app',
                  style: AppTheme.display(size: 17, color: p.onPrimary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _isSaving ? null : _skipFirstMedication,
                child: Text(
                  'Pular e cadastrar depois',
                  style: AppTheme.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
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
        fillColor: p.surface,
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

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.surfaceGlow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: p.isDark ? p.accent : p.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.body(size: 12, color: p.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
