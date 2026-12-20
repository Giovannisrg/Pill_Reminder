import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'kawaii_pill_mascot.dart';

/// Cute 2-column grid showing all 6 themes with mini mascot previews & live selection.
class ThemePickerGrid extends StatelessWidget {
  const ThemePickerGrid({
    super.key,
    required this.selectedId,
    required this.onSelect,
  });

  final AppThemeId selectedId;
  final ValueChanged<AppThemeId> onSelect;

  @override
  Widget build(BuildContext context) {
    final activePalette = AppPalette.of(context);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: AppPalettes.all.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.05,
      ),
      itemBuilder: (context, index) {
        final item = AppPalettes.all[index];
        final isSelected = item.id == selectedId;

        return GestureDetector(
          onTap: () => onSelect(item.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: item.bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? activePalette.primary : item.border,
                width: isSelected ? 2.2 : 1.2,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: item.primary.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: item.surfaceGlow,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: item.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: KawaiiPillMascot(size: 24, palette: item),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: item.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        item.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 10,
                          weight: FontWeight.w600,
                          color: item.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: item.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: item.onPrimary,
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
