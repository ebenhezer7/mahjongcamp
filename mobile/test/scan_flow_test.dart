import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mahjongcamp_app/core/models/bounding_box.dart';
import 'package:mahjongcamp_app/core/models/tile_detection.dart';
import 'package:mahjongcamp_app/core/services/remote_fastapi_inference.dart';
import 'package:mahjongcamp_app/features/scanner/presentation/ar_bounding_box_painter.dart';
import 'package:mahjongcamp_app/features/scanner/providers/scanner_provider.dart';

void main() {
  group('End-to-End Scan & Score Flow Tests', () {
    test('1. Successful /api/v1/scan-and-score updates state to resultReady', () async {
      final mockResponseJson = {
        'inference_ms': 120.5,
        'detections': [
          {
            'code': '3s',
            'name_id': '3 Bambu',
            'short_label': '3B',
            'confidence': 0.92,
            'bbox': {'x': 0.1, 'y': 0.2, 'width': 0.1, 'height': 0.2}
          }
        ],
        'scoring': {
          'status': 'valid_win',
          'is_winning_hand': true,
          'total_fan': 4,
          'melds': [
            {'type': 'chow', 'tiles': ['1s', '2s', '3s']}
          ],
          'bonus_tiles': ['f1'],
          'fan_breakdown': [
            {
              'name': 'Half Flush (Honitsu)',
              'fan': 3,
              'beginner_explanation': 'Ubin 1 suit + ubin kehormatan.'
            }
          ],
          'summary_explanation': 'Selamat! Menang 4 Fan.'
        }
      };

      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/v1/scan-and-score');
        return http.Response(jsonEncode(mockResponseJson), 200);
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
      );

      final container = ProviderContainer(
        overrides: [
          scannerRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scannerProvider.notifier);
      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      await notifier.analyzeImageBytes(dummyBytes);

      final state = notifier.readStateForTest();
      expect(state.status, ScannerStatus.resultReady);
      expect(state.result, isNotNull);
      expect(state.result!.detections.length, 1);
      expect(state.result!.scoring.totalFan, 4);
      expect(state.result!.scoring.isWinningHand, isTrue);

      final history = container.read(scanHistoryProvider);
      expect(history.length, 1);
      expect(history.first.tileCount, 1);
    });

    test('2. HTTP 400 Bad Request error sets state to error with detail message', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'Format gambar korup atau tidak valid.'}),
          400,
        );
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
      );

      final container = ProviderContainer(
        overrides: [
          scannerRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scannerProvider.notifier);
      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      await notifier.analyzeImageBytes(dummyBytes);

      final state = notifier.readStateForTest();
      expect(state.status, ScannerStatus.error);
      expect(state.errorMessage, contains('Format gambar korup atau tidak valid.'));
    });

    test('3. Timeout sets state to error with timeout message', () async {
      final mockClient = MockClient((request) async {
        await Future.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
        timeoutDuration: const Duration(milliseconds: 30),
      );

      final container = ProviderContainer(
        overrides: [
          scannerRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scannerProvider.notifier);
      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      await notifier.analyzeImageBytes(dummyBytes);

      final state = notifier.readStateForTest();
      expect(state.status, ScannerStatus.error);
      expect(state.errorMessage, contains('timeout'));
    });

    test('4. RemoteFastApiInference cleans trailing slashes from baseUrl', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'http://localhost:8000/api/v1/scan-and-score');
        return http.Response('{"detail": "bad request"}', 400);
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000/// ',
        client: mockClient,
      );

      expect(repository.baseUrl, 'http://localhost:8000');
    });

    test('5. returnToCameraView resets status, clears image, result, and error', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"detail": "error sample"}', 400);
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
      );

      final container = ProviderContainer(
        overrides: [
          scannerRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scannerProvider.notifier);
      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      await notifier.analyzeImageBytes(dummyBytes);
      expect(notifier.readStateForTest().status, ScannerStatus.error);
      expect(notifier.readStateForTest().errorMessage, isNotNull);

      notifier.returnToCameraView();
      final state = notifier.readStateForTest();
      expect(state.status, ScannerStatus.idle);
      expect(state.errorMessage, isNull);
      expect(state.imageBytes, isNull);
      expect(state.result, isNull);
      expect(state.isGalleryMode, isFalse);
    });

    test('6. ArBoundingBoxPainter correctly handles imageSize and BoxFit', () {
      const detections = [
        TileDetection(
          code: '1s',
          nameId: '1 Bambu',
          shortLabel: '1S',
          confidence: 0.95,
          bbox: BoundingBox(x: 0.1, y: 0.2, width: 0.1, height: 0.2),
        ),
      ];

      final painter1 = ArBoundingBoxPainter(
        detections: detections,
        isWinningHand: true,
        imageSize: const Size(1920, 1080),
        fit: BoxFit.contain,
      );

      final painter2 = ArBoundingBoxPainter(
        detections: detections,
        isWinningHand: true,
        imageSize: const Size(1920, 1080),
        fit: BoxFit.contain,
      );

      final painter3 = ArBoundingBoxPainter(
        detections: detections,
        isWinningHand: true,
        imageSize: const Size(1920, 1080),
        fit: BoxFit.cover,
      );

      expect(painter1.shouldRepaint(painter2), isFalse);
      expect(painter1.shouldRepaint(painter3), isTrue);
    });

    test('7. activeTabIndexProvider manages current tab state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(activeTabIndexProvider), 0);
      container.read(activeTabIndexProvider.notifier).state = 1;
      expect(container.read(activeTabIndexProvider), 1);
    });

    test('8. Re-scanning gallery photo retains isGalleryMode and imageBytes', () async {
      final mockResponseJson = {
        'inference_ms': 100.0,
        'detections': [],
        'scoring': {
          'status': 'incomplete_hand',
          'is_winning_hand': false,
          'total_fan': 0,
          'melds': [],
          'bonus_tiles': [],
          'fan_breakdown': [],
          'summary_explanation': 'Ubin belum lengkap'
        }
      };

      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode(mockResponseJson), 200);
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
      );

      final container = ProviderContainer(
        overrides: [
          scannerRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scannerProvider.notifier);
      final dummyBytes = Uint8List.fromList([10, 20, 30, 40]);

      await notifier.analyzeImageBytes(dummyBytes, isGalleryMode: true);

      final state = notifier.readStateForTest();
      expect(state.isGalleryMode, isTrue);
      expect(state.imageBytes, equals(dummyBytes));
      expect(state.status, ScannerStatus.resultReady);
    });

    test('9. RemoteFastApiInference sends MultipartFile with image/jpeg contentType', () async {
      late String capturedMultipartBody;
      final mockClient = MockClient((request) async {
        capturedMultipartBody = latin1.decode(request.bodyBytes);
        return http.Response(
          jsonEncode({
            'inference_ms': 50.0,
            'detections': [],
            'scoring': {
              'status': 'incomplete_hand',
              'is_winning_hand': false,
              'total_fan': 0,
              'melds': [],
              'bonus_tiles': [],
              'fan_breakdown': [],
              'summary_explanation': 'Ubin belum lengkap'
            }
          }),
          200,
        );
      });

      final repository = RemoteFastApiInference(
        baseUrl: 'http://localhost:8000',
        client: mockClient,
      );

      final dummyBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
      await repository.scanAndScoreImage(dummyBytes);

      final normalizedBody = capturedMultipartBody.toLowerCase();
      expect(normalizedBody, contains('name="file"'));
      expect(normalizedBody, contains('filename="scan_input.jpg"'));
      expect(normalizedBody, contains('content-type: image/jpeg'));
    });
  });
}

extension ScannerNotifierTestExt on ScannerNotifier {
  ScannerState readStateForTest() => state;
}
