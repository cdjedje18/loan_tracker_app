import 'package:flutter/material.dart';

import '../../domain/enums/loan_status.dart';

class LoanStatusBadge extends StatelessWidget {
  const LoanStatusBadge({super.key, required this.status});

  final LoanStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label, icon) = switch (status) {
      LoanStatus.active => (
        const Color(0xFFDCEEFF),
        const Color(0xFF0A58CA),
        'ACTIVE',
        Icons.schedule,
      ),
      LoanStatus.completed => (
        const Color(0xFFD9F7E8),
        const Color(0xFF1E7E34),
        'COMPLETED',
        Icons.check_circle,
      ),
      LoanStatus.overdue => (
        const Color(0xFFFFE0E0),
        const Color(0xFFC82333),
        'OVERDUE',
        Icons.warning_amber,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
