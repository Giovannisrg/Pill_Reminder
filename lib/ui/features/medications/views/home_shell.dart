import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../onboarding/views/onboarding_screen.dart';
import '../view_models/medication_view_model.dart';
import 'alarm_ringing_screen.dart';
import 'alarms_screen.dart';
import 'calendar_screen.dart';
import 'medication_form_sheet.dart';

/// Main shell with the floating pill Bottom Navigation Bar and glowing '+' FAB.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.viewModel});

  final MedicationViewModel viewModel;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.checkActiveRingingAlarm();
    }
  }

  void _openForm({Medication? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MedicationFormSheet(
        existing: existing,
        onSave: (med) => widget.viewModel.saveMedication(med),
        onDelete: existing != null
            ? () => widget.viewModel.deleteMedication(existing.id)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        if (vm.isLoading) {
          return Scaffold(
            backgroundColor: p.bg,
            body: Center(
              child: CircularProgressIndicator(color: p.primary),
            ),
          );
        }

        // First-run onboarding flow before entering the app
        if (!vm.onboardingCompleted) {
          return OnboardingScreen(viewModel: vm);
        }

        // If an alarm is currently ringing (from notification tap or test), show Tela 3.
        final ringing = vm.ringingMedication;
        if (ringing != null) {
          return AlarmRingingScreen(
            medication: ringing,
            onMarkTaken: () async {
              final today = DateTime.now();
              await vm.markDose(ringing.id, today, DoseStatus.taken);
              vm.dismissRingingScreen();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${ringing.name} marcado como tomado no calendário!',
                    ),
                  ),
                );
              }
            },
            onSnooze: () async {
              await vm.snoozeMedication(ringing);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Alarme de ${ringing.name} adiado por 10 minutos.',
                    ),
                  ),
                );
              }
            },
            onSkip: () async {
              final today = DateTime.now();
              await vm.markDose(ringing.id, today, DoseStatus.skipped);
              vm.dismissRingingScreen();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${ringing.name} marcado como pulado hoje.'),
                  ),
                );
              }
            },
          );
        }

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              IndexedStack(
                index: _activeIndex,
                children: [
                  CalendarScreen(
                    viewModel: vm,
                    onEditMedication: (med) => _openForm(existing: med),
                  ),
                  AlarmsScreen(
                    viewModel: vm,
                    onEditMedication: (med) => _openForm(existing: med),
                  ),
                ],
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 22,
                child: SafeArea(
                  top: false,
                  child: _FloatingBottomNavBar(
                    activeIndex: _activeIndex,
                    onSelectTab: (idx) => setState(() => _activeIndex = idx),
                    onTapAdd: () => _openForm(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FloatingBottomNavBar extends StatelessWidget {
  const _FloatingBottomNavBar({
    required this.activeIndex,
    required this.onSelectTab,
    required this.onTapAdd,
  });

  final int activeIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapAdd;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.navBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: p.border),
        boxShadow: [
          BoxShadow(
            color: (p.isDark ? Colors.black : p.primary)
                .withValues(alpha: p.isDark ? 0.45 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavTabItem(
              icon: Icons.calendar_today_rounded,
              label: 'Calendário',
              active: activeIndex == 0,
              onTap: () => onSelectTab(0),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTapAdd,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: p.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: p.primary.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.add_rounded,
                color: p.onPrimary,
                size: 28,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _NavTabItem(
              icon: Icons.notifications_none_rounded,
              label: 'Alarmes',
              active: activeIndex == 1,
              onTap: () => onSelectTab(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? p.primary.withValues(alpha: p.tabActiveOpacity)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: active ? p.tabActiveText : p.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTheme.body(
                  size: 13,
                  weight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? p.tabActiveText : p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
