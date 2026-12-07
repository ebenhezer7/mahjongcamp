import 'package:flutter/material.dart';
import '../../../core/models/scoring_result.dart';
import '../../../core/models/hand_validation_status.dart';
import '../../../core/theme/app_theme.dart';

class ScoreDetailSheet extends StatelessWidget {
  final ScoringResult scoring;

  const ScoreDetailSheet({
    super.key,
    required this.scoring,
  });

  Color _getStatusColor(HandValidationStatus status) {
    switch (status) {
      case HandValidationStatus.validWin:
        return AppColors.emerald;
      case HandValidationStatus.incompleteHand:
        return AppColors.amber;
      case HandValidationStatus.invalidCombination:
      case HandValidationStatus.excessTiles:
      case HandValidationStatus.noWin:
        return AppColors.rose;
    }
  }

  String _getStatusTitle(HandValidationStatus status) {
    switch (status) {
      case HandValidationStatus.validWin:
        return 'TANGAN MENANG (VALID WIN)';
      case HandValidationStatus.incompleteHand:
        return 'UBIN BELUM LENGKAP';
      case HandValidationStatus.invalidCombination:
        return 'KOMBINASI TIDAK VALID';
      case HandValidationStatus.excessTiles:
        return 'UBIN MELEBIHI BATAS';
      case HandValidationStatus.noWin:
        return 'BELUM MENANG';
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(scoring.status);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Header Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor, width: 1),
              ),
              child: Column(
                children: [
                  Text(
                    _getStatusTitle(scoring.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    scoring.summaryExplanation,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Total Fan Badge
            if (scoring.isWinningHand)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Nilai Fan:',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${scoring.totalFan} FAN',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),

            // Fan Breakdown Section
            if (scoring.fanBreakdown.isNotEmpty) ...[
              const Text(
                'Rincian Poin & Pola (Fan Breakdown):',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(height: 8),
              ...scoring.fanBreakdown.map(
                (item) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cyan.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.cyan),
                          ),
                          child: Text(
                            '+${item.fan} Fan',
                            style: const TextStyle(
                              color: AppColors.cyan,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.beginnerExplanation,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Melds List Section
            if (scoring.melds.isNotEmpty) ...[
              const Text(
                'Grup Kombinasi (Melds):',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: scoring.melds.map((meld) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${meld.type.toUpperCase()}: ${meld.tiles.join(" ")}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
