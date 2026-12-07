import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/scanner_provider.dart';
import 'ar_bounding_box_painter.dart';
import '../../scoring/presentation/score_detail_sheet.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImageFromGallery() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      final bytes = await file.readAsBytes();
      ref.read(scannerProvider.notifier).analyzeImageBytes(bytes);
    }
  }

  Future<void> _simulateCameraScan() async {
    // Generate a test dummy 200x200 pixel byte array for scanner verification
    final Uint8List dummyBytes = Uint8List.fromList(
      List.generate(200 * 200 * 3, (index) => 128),
    );
    ref.read(scannerProvider.notifier).analyzeImageBytes(dummyBytes);
  }

  @override
  Widget build(BuildContext context) {
    final scannerState = ref.watch(scannerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Scan-to-Score'),
        backgroundColor: AppColors.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library, color: AppColors.cyan),
            tooltip: 'Galeri (Demo Fallback)',
            onPressed: _pickImageFromGallery,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            tooltip: 'Reset Scanner',
            onPressed: () {
              ref.read(scannerProvider.notifier).resetScanner();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background Camera / Image View with AR Bounding Box Overlay
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: scannerState.imageBytes != null
                  ? Image.memory(
                      scannerState.imageBytes!,
                      fit: BoxFit.cover,
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_enhance,
                          size: 64,
                          color: AppColors.cyan.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Arahkan kamera ke ubin Mahjong di atas meja\natau pilih foto dari galeri.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          // Custom Painter for AR Bounding Boxes
          if (scannerState.result != null)
            Positioned.fill(
              child: CustomPaint(
                painter: ArBoundingBoxPainter(
                  detections: scannerState.result!.detections,
                  isWinningHand: scannerState.result!.scoring.isWinningHand,
                ),
              ),
            ),

          // Analyzing Loading Indicator Overlay
          if (scannerState.status == ScannerStatus.analyzing)
            Container(
              color: AppColors.background.withValues(alpha: 0.7),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.cyan),
                    SizedBox(height: 16),
                    Text(
                      'Menganalisis Ubin & Menghitung Skor AR...',
                      style: TextStyle(
                        color: AppColors.cyan,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Error Overlay Banner
          if (scannerState.status == ScannerStatus.error)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.rose.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  scannerState.errorMessage ?? 'Gagal melakukan inferensi',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ),

          // Bottom Action Bar & Trigger Button
          Positioned(
            left: 20,
            right: 20,
            bottom: 30,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (scannerState.result != null)
                  ElevatedButton.icon(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => ScoreDetailSheet(
                          scoring: scannerState.result!.scoring,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.cyan),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.analytics),
                    label: Text(
                      'Lihat Rincian Skor (${scannerState.result!.scoring.totalFan} Fan)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  onPressed: scannerState.status == ScannerStatus.analyzing
                      ? null
                      : _simulateCameraScan,
                  backgroundColor: AppColors.cyan,
                  foregroundColor: Colors.black,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text(
                    'Pindai Meja Ubin (Scan)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
