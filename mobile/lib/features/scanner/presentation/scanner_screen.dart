import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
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

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isCameraError = false;
  String? _cameraErrorMessage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        _cameraController = CameraController(
          _cameras.first,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
            _isCameraError = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isCameraError = true;
            _cameraErrorMessage = 'Tidak ada perangkat kamera yang terdeteksi.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCameraError = true;
          _cameraErrorMessage = 'Kamera tidak tersedia atau izin ditolak: $e';
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      controller.dispose();
      setState(() {
        _isCameraInitialized = false;
      });
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        final bytes = await file.readAsBytes();
        ref.read(scannerProvider.notifier).analyzeImageBytes(bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil gambar dari galeri: $e'),
            backgroundColor: AppColors.rose,
          ),
        );
      }
    }
  }

  Future<void> _captureAndScan() async {
    if (_cameraController != null &&
        _cameraController!.value.isInitialized &&
        !_cameraController!.value.isTakingPicture) {
      try {
        final XFile photo = await _cameraController!.takePicture();
        final bytes = await photo.readAsBytes();
        ref.read(scannerProvider.notifier).analyzeImageBytes(bytes);
      } catch (e) {
        _simulateCameraScan();
      }
    } else {
      _simulateCameraScan();
    }
  }

  Future<void> _simulateCameraScan() async {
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
          // Background Camera Preview / Gallery Image / Placeholder
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: scannerState.imageBytes != null
                  ? Image.memory(
                      scannerState.imageBytes!,
                      fit: BoxFit.cover,
                    )
                  : (_isCameraInitialized && _cameraController != null)
                      ? CameraPreview(_cameraController!)
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  size: 64,
                                  color: AppColors.cyan.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _isCameraError
                                      ? (_cameraErrorMessage ?? 'Kamera tidak dapat diakses')
                                      : 'Menyiapkan Kamera Real-Time...',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: _pickImageFromGallery,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.surface,
                                    foregroundColor: AppColors.cyan,
                                    side: const BorderSide(color: AppColors.cyan),
                                  ),
                                  icon: const Icon(Icons.photo_library),
                                  label: const Text('Pilih Foto dari Galeri'),
                                ),
                              ],
                            ),
                          ),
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

          // Top Status Pill (Shows detection tile count & inference time)
          Positioned(
            top: 16,
            left: 20,
            right: 20,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scannerState.result != null
                            ? (scannerState.result!.scoring.isWinningHand
                                ? AppColors.emerald
                                : AppColors.cyan)
                            : AppColors.amber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      scannerState.result != null
                          ? '${scannerState.result!.detections.length} Ubin Terdeteksi • ${scannerState.result!.inferenceMs.round()} ms'
                          : (_isCameraInitialized
                              ? 'Kamera Aktif • Siap Memindai'
                              : 'Mode Galeri / Standby'),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Analyzing Loading Overlay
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
              top: 70,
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
                      : _captureAndScan,
                  backgroundColor: AppColors.cyan,
                  foregroundColor: Colors.black,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text(
                    'Pindai Sekarang',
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
