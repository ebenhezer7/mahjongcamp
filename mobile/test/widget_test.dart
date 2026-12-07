import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mahjongcamp_app/main.dart';
import 'package:mahjongcamp_app/core/models/bounding_box.dart';
import 'package:mahjongcamp_app/core/models/tile_detection.dart';
import 'package:mahjongcamp_app/core/models/scoring_result.dart';
import 'package:mahjongcamp_app/core/models/hand_validation_status.dart';
import 'package:mahjongcamp_app/core/models/meld_group.dart';
import 'package:mahjongcamp_app/core/models/fan_breakdown_item.dart';
import 'package:mahjongcamp_app/features/scanner/presentation/ar_bounding_box_painter.dart';
import 'package:mahjongcamp_app/features/scoring/presentation/score_detail_sheet.dart';
import 'package:mahjongcamp_app/features/cheat_sheet/presentation/cheat_sheet_screen.dart';

void main() {
  testWidgets('1. MahjongCampApp renders MainShell with bottom navigation tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MahjongCampApp(),
      ),
    );

    // Verify main title in scanner tab
    expect(find.text('AR Scan-to-Score'), findsOneWidget);
    expect(find.text('AR Scan'), findsOneWidget);
    expect(find.text('Panduan Ubin'), findsOneWidget);

    // Tap on Panduan Ubin tab
    await tester.tap(find.text('Panduan Ubin'));
    await tester.pumpAndSettle();

    // Verify Cheat Sheet Screen title is visible
    expect(find.text('Panduan Ubin & Pola Mahjong'), findsOneWidget);
  });

  testWidgets('2. ArBoundingBoxPainter renders inside CustomPaint with TileDetections',
      (WidgetTester tester) async {
    const detections = [
      TileDetection(
        code: '1s',
        nameId: '1 Bambu',
        shortLabel: '1S',
        confidence: 0.95,
        bbox: BoundingBox(x: 0.1, y: 0.2, width: 0.1, height: 0.2),
      ),
      TileDetection(
        code: 'east',
        nameId: 'Angin Timur',
        shortLabel: 'E',
        confidence: 0.90,
        bbox: BoundingBox(x: 0.5, y: 0.2, width: 0.1, height: 0.2),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomPaint(
            painter: ArBoundingBoxPainter(
              detections: detections,
              isWinningHand: true,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('3. ScoreDetailSheet renders validWin and incompleteHand scenarios correctly',
      (WidgetTester tester) async {
    const validScoring = ScoringResult(
      status: HandValidationStatus.validWin,
      isWinningHand: true,
      totalFan: 4,
      melds: [
        MeldGroup(type: 'chow', tiles: ['1s', '2s', '3s']),
        MeldGroup(type: 'pung', tiles: ['east', 'east', 'east']),
        MeldGroup(type: 'pair', tiles: ['red', 'red']),
      ],
      bonusTiles: ['f1'],
      fanBreakdown: [
        FanBreakdownItem(
          name: 'Half Flush (Honitsu)',
          fan: 3,
          beginnerExplanation: 'Ubin terdiri dari 1 suit + ubin kehormatan.',
        ),
      ],
      summaryExplanation: 'Selamat! Tangan menang yang valid! Total 4 Fan.',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ScoreDetailSheet(scoring: validScoring),
        ),
      ),
    );

    expect(find.text('TANGAN MENANG (VALID WIN)'), findsOneWidget);
    expect(find.text('4 FAN'), findsOneWidget);
    expect(find.text('Half Flush (Honitsu)'), findsOneWidget);
    expect(find.text('CHOW'), findsOneWidget);
    expect(find.text('PUNG'), findsOneWidget);

    // Test incomplete hand scenario
    const incompleteScoring = ScoringResult(
      status: HandValidationStatus.incompleteHand,
      isWinningHand: false,
      totalFan: 0,
      melds: [],
      bonusTiles: [],
      fanBreakdown: [],
      summaryExplanation: 'Ubin utama belum lengkap (3/14 ubin).',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ScoreDetailSheet(scoring: incompleteScoring),
        ),
      ),
    );

    expect(find.text('UBIN BELUM LENGKAP'), findsOneWidget);
    expect(find.text('Ubin utama belum lengkap (3/14 ubin).'), findsOneWidget);
  });

  testWidgets('4. CheatSheetScreen filter chips interaction filters content properly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CheatSheetScreen(),
      ),
    );

    // Verify initial "Semua" chip is selected
    expect(find.text('Rumus Menang Pemula:'), findsOneWidget);
    expect(find.text('1. Mengenal Jenis Ubin'), findsOneWidget);

    // Tap "Pola Kombinasi" filter chip
    await tester.tap(find.text('Pola Kombinasi'));
    await tester.pumpAndSettle();

    // Verify Pola Kombinasi section header is present
    expect(find.text('2. Pola Kombinasi Utama'), findsOneWidget);
    expect(find.text('1. Mengenal Jenis Ubin'), findsNothing);
  });
}
