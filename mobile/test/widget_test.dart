import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mahjongcamp_app/main.dart';
import 'package:mahjongcamp_app/core/models/bounding_box.dart';
import 'package:mahjongcamp_app/core/models/tile_detection.dart';
import 'package:mahjongcamp_app/core/models/scoring_result.dart';
import 'package:mahjongcamp_app/core/models/hand_validation_status.dart';
import 'package:mahjongcamp_app/core/models/meld_group.dart';
import 'package:mahjongcamp_app/core/models/fan_breakdown_item.dart';
import 'package:mahjongcamp_app/core/services/remote_fastapi_inference.dart';
import 'package:mahjongcamp_app/features/scanner/presentation/ar_bounding_box_painter.dart';
import 'package:mahjongcamp_app/features/scanner/presentation/scanner_screen.dart';
import 'package:mahjongcamp_app/features/scanner/providers/scanner_provider.dart';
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

  testWidgets('5. ScannerScreen places Total Skor badge beside Scan button and opens ScoreDetailSheet',
      (WidgetTester tester) async {
    final mockResponseJson = {
      'inference_ms': 95.0,
      'detections': [
        {
          'code': '1s',
          'name_id': '1 Bambu',
          'short_label': '1S',
          'confidence': 0.94,
          'bbox': {'x': 0.1, 'y': 0.3, 'width': 0.08, 'height': 0.15}
        },
        {
          'code': '2s',
          'name_id': '2 Bambu',
          'short_label': '2S',
          'confidence': 0.92,
          'bbox': {'x': 0.2, 'y': 0.3, 'width': 0.08, 'height': 0.15}
        },
        {
          'code': '3s',
          'name_id': '3 Bambu',
          'short_label': '3S',
          'confidence': 0.91,
          'bbox': {'x': 0.3, 'y': 0.3, 'width': 0.08, 'height': 0.15}
        },
        {
          'code': 'red',
          'name_id': 'Naga Merah',
          'short_label': 'RED',
          'confidence': 0.90,
          'bbox': {'x': 0.45, 'y': 0.3, 'width': 0.08, 'height': 0.15}
        },
        {
          'code': 'red',
          'name_id': 'Naga Merah',
          'short_label': 'RED',
          'confidence': 0.89,
          'bbox': {'x': 0.55, 'y': 0.3, 'width': 0.08, 'height': 0.15}
        },
      ],
      'scoring': {
        'status': 'incomplete_hand',
        'is_winning_hand': false,
        'total_fan': 0,
        'melds': [
          {'type': 'chow', 'tiles': ['1s', '2s', '3s']},
          {'type': 'pair', 'tiles': ['red', 'red']},
        ],
        'bonus_tiles': [],
        'fan_breakdown': [
          {
            'name': 'Saran Kombinasi Pemula',
            'fan': 0,
            'beginner_explanation': 'Sepasang Naga Merah (red): butuh 1 lagi untuk jadi Pung'
          }
        ],
        'summary_explanation': 'Ubin utama belum lengkap (5/14 ubin). Saran pemula: Sepasang Naga Merah (red): butuh 1 lagi untuk jadi Pung.'
      }
    };

    final mockClient = MockClient((request) async {
      return http.Response(jsonEncode(mockResponseJson), 200);
    });

    final repo = RemoteFastApiInference(
      baseUrl: 'http://localhost:8000',
      client: mockClient,
    );

    final container = ProviderContainer(
      overrides: [
        scannerRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ScannerScreen(),
        ),
      ),
    );

    // Simulasikan hasil scan masuk dengan byte PNG 1x1 yang valid untuk Image.memory
    final valid1x1Png = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);
    await container
        .read(scannerProvider.notifier)
        .analyzeImageBytes(valid1x1Png, isGalleryMode: true);
    await tester.pumpAndSettle();

    final scanBtn = find.byKey(const Key('scan_action_button'));
    final scoreBadge = find.byKey(const Key('total_score_badge'));
    final tipsBanner = find.byKey(const Key('beginner_tips_banner'));

    expect(scanBtn, findsOneWidget);
    expect(scoreBadge, findsOneWidget);
    expect(tipsBanner, findsOneWidget);
    expect(find.text('Pindai Foto Ini'), findsOneWidget);
    expect(find.text('0 Fan'), findsOneWidget);

    // Verifikasi posisi Total Skor berada di sebelah kanan tombol Pindai dalam satu baris
    final scanRect = tester.getRect(scanBtn);
    final badgeRect = tester.getRect(scoreBadge);
    expect(badgeRect.left, greaterThan(scanRect.right - 1.0));
    expect((badgeRect.center.dy - scanRect.center.dy).abs(), lessThan(4.0));

    // Ketuk badge Total Skor -> membuka ScoreDetailSheet dengan melds dan saran pemula
    await tester.tap(scoreBadge);
    await tester.pumpAndSettle();

    expect(find.text('UBIN BELUM LENGKAP'), findsOneWidget);
    expect(find.text('Saran Kombinasi Pemula'), findsOneWidget);
    expect(find.text('CHOW'), findsOneWidget);
    expect(find.text('PAIR'), findsOneWidget);
  });
}
