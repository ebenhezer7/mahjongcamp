import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/scan_and_score_response.dart';
import '../../../core/services/inference_repository.dart';
import '../../../core/services/remote_fastapi_inference.dart';

enum ScannerStatus {
  idle,
  scanning,
  analyzing,
  resultReady,
  error,
}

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

  ScannerNotifier({required this.repository})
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

final scannerProvider = StateNotifierProvider<ScannerNotifier, ScannerState>((ref) {
  final repo = ref.watch(scannerRepositoryProvider);
  return ScannerNotifier(repository: repo);
});
