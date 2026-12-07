import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/scan_and_score_response.dart';
import 'inference_repository.dart';

class RemoteFastApiInference implements InferenceRepository {
  final String baseUrl;

  RemoteFastApiInference({
    String? baseUrl,
  }) : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:8000',
            );

  @override
  Future<ScanAndScoreResponse> scanAndScoreImage(Uint8List imageBytes) async {
    final uri = Uri.parse('$baseUrl/api/v1/scan-and-score');
    final request = http.MultipartRequest('POST', uri);
    
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: 'scan_input.jpg',
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      return ScanAndScoreResponse.fromJson(jsonMap);
    } else {
      throw Exception(
        'Server returned HTTP status ${response.statusCode}: ${response.body}',
      );
    }
  }
}
