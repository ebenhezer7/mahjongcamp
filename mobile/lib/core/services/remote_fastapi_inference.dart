import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/scan_and_score_response.dart';
import 'inference_repository.dart';

class InferenceException implements Exception {
  final String message;
  InferenceException(this.message);

  @override
  String toString() => message;
}

class RemoteFastApiInference implements InferenceRepository {
  final String baseUrl;
  final http.Client _client;
  final Duration timeoutDuration;

  RemoteFastApiInference({
    String? baseUrl,
    http.Client? client,
    this.timeoutDuration = const Duration(seconds: 10),
  })  : baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'API_BASE_URL',
                  defaultValue: 'http://10.0.2.2:8000',
                ))
            .trim()
            .replaceAll(RegExp(r'/+$'), ''),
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
        contentType: MediaType('image', 'jpeg'),
      ),
    );

    try {
      final streamedResponse = await _client.send(request).timeout(timeoutDuration);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
        return ScanAndScoreResponse.fromJson(jsonMap);
      } else if (response.statusCode == 400) {
        String detail = 'Format gambar tidak valid.';
        try {
          final errBody = jsonDecode(response.body);
          if (errBody is Map && errBody['detail'] != null) {
            detail = errBody['detail'].toString();
          }
        } catch (_) {}
        throw InferenceException('Gagal memproses gambar: $detail');
      } else {
        String detail = '';
        try {
          final errBody = jsonDecode(response.body);
          if (errBody is Map && errBody['detail'] != null) {
            detail = errBody['detail'].toString();
          }
        } catch (_) {}
        if (detail.isNotEmpty) {
          throw InferenceException(
            'Server error (HTTP ${response.statusCode}): $detail',
          );
        }
        throw InferenceException(
          'Server mengembalikan status HTTP ${response.statusCode}. Periksa konfigurasi backend.',
        );
      }
    } on TimeoutException {
      throw InferenceException(
        'Koneksi ke server AI timeout (${timeoutDuration.inSeconds} detik). Pastikan server backend FastAPI berjalan dan IP/URL sudah benar.',
      );
    } on SocketException {
      throw InferenceException(
        'Gagal terhubung ke server backend FastAPI. Periksa koneksi jaringan dan URL server ($baseUrl).',
      );
    } on InferenceException {
      rethrow;
    } catch (e) {
      throw InferenceException('Kesalahan jaringan: $e');
    }
  }
}
