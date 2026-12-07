import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/scan_and_score_response.dart';
import 'inference_repository.dart';

class RemoteFastApiInference implements InferenceRepository {
  final String baseUrl;
  final http.Client _client;

  RemoteFastApiInference({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:8000',
            ),
        _client = client ?? http.Client();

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

    try {
      final streamedResponse = await _client.send(request).timeout(
            const Duration(seconds: 10),
          );
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
        return ScanAndScoreResponse.fromJson(jsonMap);
      } else if (response.statusCode == 400) {
        try {
          final errBody = jsonDecode(response.body);
          final detail = errBody['detail'] ?? 'Format gambar tidak valid.';
          throw Exception('Gagal memproses gambar: $detail');
        } catch (_) {
          throw Exception('Format gambar tidak valid atau gagal diproses server.');
        }
      } else {
        throw Exception(
          'Server mengembalikan status HTTP ${response.statusCode}. Periksa konfigurasi backend.',
        );
      }
    } on TimeoutException {
      throw Exception(
        'Koneksi ke server AI timeout (10 detik). Pastikan server backend FastAPI berjalan dan IP/URL sudah benar.',
      );
    } on SocketException {
      throw Exception(
        'Gagal terhubung ke server backend FastAPI. Periksa koneksi jaringan dan URL server ($baseUrl).',
      );
    } catch (e) {
      if (e.toString().contains('Exception:')) {
        rethrow;
      }
      throw Exception('Kesalahan jaringan: $e');
    }
  }
}
