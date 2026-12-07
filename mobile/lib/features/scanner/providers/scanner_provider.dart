import 'dart:typed_data';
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

  const ScannerState({
    required this.status,
    this.result,
    this.errorMessage,
    this.imageBytes,
  });

  ScannerState copyWith({
    ScannerStatus? status,
    ScanAndScoreResponse? result,
    String? errorMessage,
    Uint8List? imageBytes,
    bool clearImage = false,
  }) {
    return ScannerState(
      status: status ?? this.status,
      result: result ?? this.result,
      errorMessage: errorMessage,
      imageBytes: clearImage ? null : (imageBytes ?? this.imageBytes),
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

  Future<void> analyzeImageBytes(Uint8List bytes) async {
    state = state.copyWith(
      status: ScannerStatus.analyzing,
      imageBytes: bytes,
      errorMessage: null,
    );

    try {
      final response = await repository.scanAndScoreImage(bytes);
      state = state.copyWith(
        status: ScannerStatus.resultReady,
        result: response,
      );
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = state.copyWith(
        status: ScannerStatus.error,
        errorMessage: msg,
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
      result: null,
    );
  }
}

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
