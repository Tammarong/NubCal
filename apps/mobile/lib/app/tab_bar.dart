import 'package:flutter/material.dart';

import '../ui/core/theme/theme.dart';
import '../ui/core/widgets/wellness.dart';

/// The black pill at the bottom. Its middle button adds a meal.
class PillTabBar extends StatelessWidget {
  const PillTabBar({
    required this.selected,
    required this.onSelected,
    required this.onAdd,
    super.key,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  static const _tabs = [
    (Icons.calendar_month_rounded, 'Home'),
    (Icons.menu_book_rounded, 'Meals'),
    (Icons.insert_chart_rounded, 'Walking'),
    (Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
    child: ContentRail(
      child: Material(
        color: ink,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final (index, (icon, label)) in _tabs.indexed) ...[
                if (index == 2)
                  Expanded(
                    child: _TabButton(
                      icon: Icons.add_circle_rounded,
                      label: 'Add meal',
                      onTap: onAdd,
                    ),
                  ),
                Expanded(
                  child: _TabButton(
                    icon: icon,
                    label: label,
                    selected: index == selected,
                    onTap: () => onSelected(index),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Null for a button that is not a tab.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected ?? false;
    return Semantics(
      selected: selected,
      button: true,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          highlightColor: const Color(0x22FFFFFF),
          splashColor: const Color(0x22FFFFFF),
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
                Icon(
                  icon,
                  size: 25,
                  color: isSelected ? Colors.white : const Color(0xFF8E8E8E),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? Colors.white : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
