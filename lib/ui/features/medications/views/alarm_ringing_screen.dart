import 'package:material_ui/material_ui.dart';

import '../../../../data/services/alarm_sound_service.dart';
import '../../../../domain/models/medication.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/medication_colors.dart';
import '../../../core/widgets/kawaii_pill_mascot.dart';

/// Tela 3: Alarme Tocando — assume integralmente a cor escolhida para aquele
/// remédio (ou a cor do tema ativo se o usuário deixou em "Tema").
class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({
    super.key,
    required this.medication,
    required this.onMarkTaken,
    required this.onSnooze,
    required this.onSkip,
  });

  final Medication medication;
  final VoidCallback onMarkTaken;
  final VoidCallback onSnooze;
  final VoidCallback onSkip;

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  final AlarmSoundService _soundService = AlarmSoundService();
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _isMuted = !widget.medication.ringLikeAlarm;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.medication.ringLikeAlarm) {
      _soundService.startRinging();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _soundService.dispose();
    super.dispose();
  }

  Future<void> _toggleMute() async {
    if (_isMuted) {
      setState(() => _isMuted = false);
      await _soundService.startRinging();
    } else {
      setState(() => _isMuted = true);
      await _soundService.stopRinging();
    }
  }

  void _handleAction(VoidCallback callback) {
    _soundService.stopRinging();
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final med = widget.medication;
    final mc = MedicationAccent.resolve(med.color, p);
    final subtitle =
        med.notes.isNotEmpty ? '${med.dosage} • ${med.notes}' : med.dosage;

    return Scaffold(
      backgroundColor: mc.ringBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 44).clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top mute toggle + badge + big time
                    Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: _toggleMute,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: mc.ringCardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: mc.ringBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isMuted
                                        ? Icons.volume_off_rounded
                                        : Icons.volume_up_rounded,
                                    size: 16,
                                    color: _isMuted ? p.textMuted : mc.tintText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isMuted ? 'Sem som' : 'Tocando',
                                    style: AppTheme.body(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color:
                                          _isMuted ? p.textMuted : mc.tintText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: mc.main.withValues(
                              alpha: p.isDark ? 0.22 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: mc.main.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 16,
                                color: mc.tintText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'HORA DO REMÉDIO',
                                style: AppTheme.body(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: mc.tintText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          med.formattedTime,
                          style: AppTheme.display(
                            size: 60,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),

                    // Pulsing Kawaii Mascot in the medication's color
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: Container(
                        width: 184,
                        height: 184,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: mc.main.withValues(alpha: 0.13),
                          border: Border.all(
                            color: mc.main.withValues(alpha: 0.32),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 138,
                          height: 138,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: mc.main.withValues(alpha: 0.24),
                          ),
                          alignment: Alignment.center,
                          child: KawaiiPillMascot(
                            size: 98,
                            topColor: mc.pillTop,
                            bottomColor: mc.pillBot,
                            faceColor: mc.pillFace,
                          ),
                        ),
                      ),
                    ),

                    // Medication Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: mc.ringCardBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: mc.main.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            med.name,
                            textAlign: TextAlign.center,
                            style: AppTheme.display(
                              size: 24,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              size: 14,
                              weight: FontWeight.w600,
                              color: mc.tintText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sua resposta será salva no calendário de hoje',
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              size: 12,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action Buttons
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: mc.main.withValues(alpha: 0.42),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _handleAction(widget.onMarkTaken),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: mc.main,
                                foregroundColor: mc.onMain,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              icon: const Icon(Icons.check_rounded, size: 22),
                              label: Text(
                                'Sim, já tomei!',
                                style: AppTheme.display(
                                  size: 18,
                                  color: mc.onMain,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _handleAction(widget.onSnooze),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: mc.ringCardBg,
                                  foregroundColor: mc.tintText,
                                  side: BorderSide(color: mc.ringBorder),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.access_time_rounded,
                                  size: 17,
                                  color: mc.tintText,
                                ),
                                label: Text(
                                  'Adiar 10m',
                                  style: AppTheme.body(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: mc.tintText,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _handleAction(widget.onSkip),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: p.skipBg,
                                  foregroundColor: p.skip,
                                  side: BorderSide(
                                    color: p.skip.withValues(alpha: 0.35),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: Text(
                                  'Não vou tomar',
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
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
