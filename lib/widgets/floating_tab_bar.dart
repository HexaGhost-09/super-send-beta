import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import 'glass.dart';

class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.folder_outlined, Icons.folder_rounded, 'All Shares'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 72,
      child: GlassCard(
        radius: 36,
        fillOpacity: .48,
        shadowOpacity: .10,
        shadowDy: 8,
        shadowBlur: 24,
        padding: const EdgeInsets.all(6),
        child: Row(children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(color: i == index ? p.tabSelected : Colors.transparent, borderRadius: BorderRadius.circular(30)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(i == index ? _items[i].$2 : _items[i].$1, size: 23, color: i == index ? p.accent : p.textSecondary),
                    const SizedBox(height: 3),
                    Text(_items[i].$3, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: i == index ? p.accent : p.textSecondary)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
