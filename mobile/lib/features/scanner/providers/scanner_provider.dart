import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/scan_and_score_response.dart';
import '../../../core/models/scoring_result.dart';
import '../../../core/services/inference_repository.dart';
import '../../../core/services/remote_fastapi_inference.dart';

enum ScannerStatus {
  idle,
  scanning,
  analyzing,
  resultReady,
  error,
}

class ScanHistoryItem {
  final ScoringResult scoring;
  final int tileCount;
  final DateTime timestamp;

  const ScanHistoryItem({
    required this.scoring,
    required this.tileCount,
    required this.timestamp,
  });
}

class ScanHistoryNotifier extends StateNotifier<List<ScanHistoryItem>> {
  ScanHistoryNotifier() : super([]);

  void addHistoryItem(ScanHistoryItem item) {
    state = [item, ...state];
  }

  void clearHistory() {
    state = [];
  }
}

final scanHistoryProvider =
    StateNotifierProvider<ScanHistoryNotifier, List<ScanHistoryItem>>((ref) {
  return ScanHistoryNotifier();
});

class ScannerState {
  final ScannerStatus status;
  final ScanAndScoreResponse? result;
  final String? errorMessage;
  final Uint8List? imageBytes;
  final Size? imageSize;

  /// True bila gambar berasal dari Galeri (Mode Demo), false bila dari kamera live.
  final bool isGalleryMode;

  const ScannerState({
    required this.status,
    this.result,
    this.errorMessage,
    this.imageBytes,
    this.imageSize,
    this.isGalleryMode = false,
  });

  ScannerState copyWith({
    ScannerStatus? status,
    ScanAndScoreResponse? result,
    String? errorMessage,
    Uint8List? imageBytes,
    Size? imageSize,
    bool clearImage = false,
    bool clearResult = false,
    bool clearError = false,
    bool? isGalleryMode,
  }) {
    return ScannerState(
      status: status ?? this.status,
      result: clearResult ? null : (result ?? this.result),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      imageBytes: clearImage ? null : (imageBytes ?? this.imageBytes),
      imageSize: clearImage ? null : (imageSize ?? this.imageSize),
      isGalleryMode: isGalleryMode ?? this.isGalleryMode,
    );
  }
}

class ScannerNotifier extends StateNotifier<ScannerState> {
  final InferenceRepository repository;
  final Ref ref;

  ScannerNotifier({required this.repository, required this.ref})
      : super(const ScannerState(status: ScannerStatus.idle));

  void startScanning() {
    state = state.copyWith(status: ScannerStatus.scanning);
  }

  Future<void> analyzeImageBytes(
    Uint8List bytes, {
    bool isGalleryMode = false,
    Size? imageSize,
  }) async {
    Size? decodedSize = imageSize;
    if (decodedSize == null) {
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        decodedSize = Size(
          frame.image.width.toDouble(),
          frame.image.height.toDouble(),
        );
      } catch (_) {}
    }

    state = state.copyWith(
      status: ScannerStatus.analyzing,
      imageBytes: bytes,
      imageSize: decodedSize,
      isGalleryMode: isGalleryMode,
      clearError: true,
    );

    try {
      final response = await repository.scanAndScoreImage(bytes);
      state = state.copyWith(
        status: ScannerStatus.resultReady,
        result: response,
      );

      // Simpan otomatis ke Riwayat Skor Sesi
      ref.read(scanHistoryProvider.notifier).addHistoryItem(
            ScanHistoryItem(
              scoring: response.scoring,
              tileCount: response.detections.length,
              timestamp: DateTime.now(),
            ),
          );
    } catch (e) {
      state = state.copyWith(
        status: ScannerStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  void resetScanner() {
    state = const ScannerState(status: ScannerStatus.idle);
  }

  void returnToCameraView() {
    state = state.copyWith(
      status: ScannerStatus.idle,
      clearImage: true,
      clearResult: true,
      clearError: true,
      isGalleryMode: false,
    );
  }
}

final activeTabIndexProvider = StateProvider<int>((ref) => 0);

final apiBaseUrlProvider = StateProvider<String>((ref) {
  return const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
});

final scannerRepositoryProvider = Provider<InferenceRepository>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return RemoteFastApiInference(baseUrl: baseUrl);
});

final scannerProvider =
    StateNotifierProvider<ScannerNotifier, ScannerState>((ref) {
  final repo = ref.watch(scannerRepositoryProvider);
  return ScannerNotifier(repository: repo, ref: ref);
});
