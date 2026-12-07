import 'dart:typed_data';
import '../models/scan_and_score_response.dart';

abstract class InferenceRepository {
  Future<ScanAndScoreResponse> scanAndScoreImage(Uint8List imageBytes);
}
