import 'package:flutter/material.dart';

class ScoreBadge extends StatelessWidget {
  final double score;
  const ScoreBadge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100).clamp(0, 100).toStringAsFixed(0);

    final Color color;
    final IconData icon;
    if (score >= 0.75) {
      color = Colors.green;
      icon = Icons.verified_rounded;
    } else if (score >= 0.45) {
      color = Colors.orange;
      icon = Icons.error_outline_rounded;
    } else {
      color = Colors.red;
      icon = Icons.warning_amber_rounded;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            '%$pct',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: .2,
            ),
          ),
        ],
      ),
    );
  }
}
