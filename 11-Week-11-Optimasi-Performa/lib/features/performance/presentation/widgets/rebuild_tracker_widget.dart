import 'package:flutter/material.dart';

/// Widget visual untuk menampilkan badge counter frekuensi rebuild widget
class RebuildCounterBadge extends StatelessWidget {
  const RebuildCounterBadge({
    super.key,
    required this.count,
    required this.label,
    this.isOptimized = false,
  });

  final int count;
  final String label;
  final bool isOptimized;

  @override
  Widget build(BuildContext context) {
    final bgColor = isOptimized
        ? (count <= 1 ? Colors.green.shade100 : Colors.teal.shade100)
        : (count > 5 ? Colors.red.shade100 : Colors.amber.shade100);

    final textColor = isOptimized
        ? (count <= 1 ? Colors.green.shade900 : Colors.teal.shade900)
        : (count > 5 ? Colors.red.shade900 : Colors.amber.shade900);

    final borderColor = isOptimized
        ? (count <= 1 ? Colors.green.shade400 : Colors.teal.shade400)
        : (count > 5 ? Colors.red.shade400 : Colors.amber.shade400);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOptimized ? Icons.check_circle_outline : Icons.replay_outlined,
            size: 16,
            color: textColor,
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count kali',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
