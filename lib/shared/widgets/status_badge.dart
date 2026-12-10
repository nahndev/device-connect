import 'package:flutter/material.dart';

/// A colored dot followed by a label.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.color, required this.label, super.key});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: color),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color)),
    ],
  );
}
