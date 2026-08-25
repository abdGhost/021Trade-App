import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class ChangeChip extends StatelessWidget {
  const ChangeChip({
    required this.percent,
    required this.amount,
    super.key,
  });

  final double percent;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final positive = percent >= 0;
    final color = positive ? AppColors.green : AppColors.red;
    final sign = positive ? '+' : '';

    return Container(
      width: 74,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$sign${percent.toStringAsFixed(2)}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '$sign${amount.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
