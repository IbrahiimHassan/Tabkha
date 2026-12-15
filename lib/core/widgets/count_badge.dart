import 'package:flutter/material.dart';

/// A red circle with a white number on top-right of [child] (cart items, new
/// orders). Hidden when [count] is zero; numbers above 99 show as "99+".
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: count > 0,
    backgroundColor: const Color(0xFFD32F2F),
    textColor: Colors.white,
    label: Text(
      count > 99 ? '99+' : '$count',
      key: const Key('count-badge-label'),
    ),
    child: child,
  );
}
