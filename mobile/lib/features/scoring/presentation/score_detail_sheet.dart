import 'package:flutter/material.dart';
import '../../../core/models/scoring_result.dart';
import '../../../core/models/hand_validation_status.dart';
import '../../../core/theme/app_theme.dart';

String getTileUnicode(String code) {
  final clean = code.trim().toLowerCase();
  const map = {
    "1p": "🀙", "2p": "🀚", "3p": "🀛", "4p": "🀜", "5p": "🀝", "6p": "🀞", "7p": "🀟", "8p": "🀠", "9p": "🀡",
    "1s": "🀐", "2s": "🀑", "3s": "🀒", "4s": "🀓", "5s": "🀔", "6s": "🀕", "7s": "🀖", "8s": "🀗", "9s": "🀘",
    "1m": "🀇", "2m": "🀈", "3m": "🀉", "4m": "🀊", "5m": "🀋", "6m": "🀌", "7m": "🀍", "8m": "🀎", "9m": "🀏",
    "east": "🀀", "south": "🀁", "west": "🀂", "north": "🀃",
    "red": "🀄", "green": "🀅", "white": "🀆",
    "f1": "🀢", "f2": "🀣", "f3": "🀤", "f4": "🀥",
    "s1": "🀦", "s2": "🀧", "s3": "🀨", "s4": "🀩",
  };
  return map[clean] ?? "🀫";
}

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

  Color _getMeldColor(String type) {
    switch (type.toLowerCase()) {
      case 'chow':
        return AppColors.softEmerald;
      case 'pung':
        return AppColors.emerald;
      case 'kong':
        return AppColors.amber;
      case 'pair':
        return AppColors.rose;
      case 'bonus':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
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
            if (scoring.isWinningHand ||
                scoring.totalFan > 0 ||
                scoring.melds.isNotEmpty ||
                scoring.fanBreakdown.isNotEmpty)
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
                      color: scoring.isWinningHand ? AppColors.primary : AppColors.amber,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${scoring.totalFan} FAN',
                      style: const TextStyle(
                        color: Colors.white,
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
                  color: AppColors.primary,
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
                            color: (item.fan > 0 ? AppColors.primary : AppColors.amber)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: item.fan > 0 ? AppColors.primary : AppColors.amber,
                            ),
                          ),
                          child: Text(
                            item.fan > 0 ? '+${item.fan} Fan' : 'Saran',
                            style: TextStyle(
                              color: item.fan > 0 ? AppColors.primary : AppColors.amber,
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

            // Visual Meld Combination Group Cards
            if (scoring.melds.isNotEmpty) ...[
              const Text(
                'Grup Kombinasi Visual (Melds):',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: scoring.melds.map((meld) {
                  final meldColor = _getMeldColor(meld.type);
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: meldColor.withValues(alpha: 0.6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: meldColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            meld.type.toUpperCase(),
                            style: TextStyle(
                              color: meldColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: meld.tiles.map((tileCode) {
                            final symbol = getTileUnicode(tileCode);
                            return Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    symbol,
                                    style: const TextStyle(
                                      fontSize: 20,
                                    ),
                                  ),
                                  Text(
                                    tileCode.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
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
