import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Arabic / English pill toggle (keys `lang-ar`, `lang-en`).
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({
    super.key,
    required this.isArabic,
    required this.arabicLabel,
    required this.englishLabel,
    required this.onChanged,
  });
  final bool isArabic;
  final String arabicLabel;
  final String englishLabel;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String key, String label, bool selected, String code) => Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            key: Key(key),
            onTap: () => onChanged(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.onSurfaceVariant,
                  )),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('lang-ar', arabicLabel, isArabic, 'ar'),
        seg('lang-en', englishLabel, !isArabic, 'en'),
      ]),
    );
  }
}
