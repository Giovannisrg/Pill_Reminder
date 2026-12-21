import 'package:material_ui/material_ui.dart';

import '../../../domain/models/medication.dart';
import '../theme/app_theme.dart';
import '../theme/medication_colors.dart';

/// Cute per-medication color picker (Theme default + 8 distinct colors),
/// modeled alongside the icon selector.
class MedicationColorPicker extends StatelessWidget {
  const MedicationColorPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final MedicationColorId selected;
  final ValueChanged<MedicationColorId> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: MedicationColorId.values.map((colorId) {
        final isSelected = selected == colorId;
        final accent = MedicationAccent.resolve(colorId, palette);
        final isThemeDefault = colorId == MedicationColorId.themeDefault;

        return GestureDetector(
          onTap: () => onSelect(colorId),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isThemeDefault ? palette.surfaceGlow : accent.main,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? (palette.isDark ? Colors.white : palette.textPrimary)
                        : isThemeDefault
                            ? palette.primary
                            : accent.soft.withValues(alpha: 0.65),
                    width: isSelected ? 2.6 : 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: accent.main.withValues(alpha: 0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: isSelected
                    ? Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: isThemeDefault ? palette.primary : accent.onMain,
                      )
                    : isThemeDefault
                        ? Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                            color: palette.isDark
                                ? palette.accent
                                : palette.primary,
                          )
                        : null,
              ),
              const SizedBox(height: 4),
              Text(
                accent.label,
                style: AppTheme.body(
                  size: 10,
                  weight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected
                      ? palette.textPrimary
                      : palette.textSecondary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
