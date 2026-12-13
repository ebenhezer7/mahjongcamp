import 'dart:async';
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

  bool _isAutoScanActive = false;
  Timer? _autoScanTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  bool _isInitializingCamera = false;

  Future<void> _initializeCamera() async {
    if (_isInitializingCamera) return;
    _isInitializingCamera = true;
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        final controller = CameraController(
          _cameras.first,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await controller.initialize();
        if (mounted) {
          setState(() {
            _cameraController = controller;
            _isCameraInitialized = true;
            _isCameraError = false;
          });
        } else {
          await controller.dispose();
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
    } finally {
      _isInitializingCamera = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _stopAutoScan();
      final CameraController? controller = _cameraController;
      _cameraController = null;
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
      controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (!_isCameraInitialized && _cameraController == null && !_isInitializingCamera) {
        _initializeCamera();
      }
    }
  }

  @override
  void dispose() {
    _stopAutoScan();
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  void _stopAutoScan() {
    _autoScanTimer?.cancel();
    _autoScanTimer = null;
    if (_isAutoScanActive && mounted) {
      setState(() {
        _isAutoScanActive = false;
      });
    }
  }

  void _toggleAutoScan() {
    if (_isAutoScanActive) {
      _stopAutoScan();
    } else {
      if (!_isCameraInitialized || _cameraController == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Auto-Scan membutuhkan kamera yang aktif.'),
            backgroundColor: AppColors.amber,
          ),
        );
        return;
      }
      setState(() {
        _isAutoScanActive = true;
      });
      _autoScanTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        final state = ref.read(scannerProvider);
        if (state.status != ScannerStatus.analyzing) {
          _captureAndScan();
        }
      });
    }
  }

  Future<void> _pickImageFromGallery() async {
    _stopAutoScan();
    if (ref.read(scannerProvider).status == ScannerStatus.analyzing) {
      return;
    }
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        final bytes = await file.readAsBytes();
        ref.read(scannerProvider.notifier).analyzeImageBytes(
          bytes,
          isGalleryMode: true,
        );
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
    if (ref.read(scannerProvider).status == ScannerStatus.analyzing) {
      return;
    }
    if (_cameraController != null &&
        _cameraController!.value.isInitialized &&
        !_cameraController!.value.isTakingPicture) {
      try {
        final XFile photo = await _cameraController!.takePicture();
        final bytes = await photo.readAsBytes();
        ref.read(scannerProvider.notifier).analyzeImageBytes(
          bytes,
          isGalleryMode: false,
        );
      } catch (e) {
        if (mounted && !_isAutoScanActive) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal mengambil gambar dari kamera: $e'),
              backgroundColor: AppColors.rose,
            ),
          );
        }
      }
    } else if (!_isCameraInitialized) {
      if (mounted && !_isAutoScanActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kamera tidak aktif. Gunakan tombol Galeri untuk memilih foto.',
            ),
            backgroundColor: AppColors.amber,
          ),
        );
      }
    }
  }

  void _openServerSettingsDialog() {
    _stopAutoScan();
    final currentUrl = ref.read(apiBaseUrlProvider);
    final controller = TextEditingController(text: currentUrl);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Row(
            children: [
              Icon(Icons.settings, color: AppColors.cyan),
              SizedBox(width: 8),
              Text(
                'Pengaturan URL Server',
                style: TextStyle(fontSize: 16, color: AppColors.textPrimary),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan URL backend FastAPI untuk sesi demo:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'API Base URL',
                  hintText: 'http://192.168.1.100:8000',
                  labelStyle: TextStyle(color: AppColors.cyan),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.cyan),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final newUrl = controller.text.trim().replaceAll(RegExp(r'/+$'), '');
                if (newUrl.isNotEmpty) {
                  ref.read(apiBaseUrlProvider.notifier).state = newUrl;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('URL Server diperbarui: $newUrl'),
                      backgroundColor: AppColors.emerald,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cyan,
                foregroundColor: Colors.black,
              ),
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showScoreDetail() {
    _stopAutoScan();
    final state = ref.read(scannerProvider);
    if (state.result != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ScoreDetailSheet(
          scoring: state.result!.scoring,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(activeTabIndexProvider, (previous, next) {
      if (next != 0) {
        _stopAutoScan();
      }
    });

    final scannerState = ref.watch(scannerProvider);
    final isWinning = scannerState.result?.scoring.isWinningHand ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Scan-to-Score'),
        backgroundColor: AppColors.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _isAutoScanActive ? Icons.sync : Icons.sync_disabled,
              color: _isAutoScanActive ? AppColors.emerald : AppColors.textSecondary,
            ),
            tooltip: _isAutoScanActive ? 'Auto-Scan Aktif' : 'Auto-Scan Mati',
            onPressed: _toggleAutoScan,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: AppColors.cyan),
            tooltip: 'Pengaturan Server URL',
            onPressed: _openServerSettingsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.photo_library, color: AppColors.cyan),
            tooltip: 'Galeri (Demo Fallback)',
            onPressed: _pickImageFromGallery,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            tooltip: 'Reset Scanner',
            onPressed: () {
              _stopAutoScan();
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
              child: scannerState.isGalleryMode &&
                      scannerState.imageBytes != null
                  ? Image.memory(
                      scannerState.imageBytes!,
                      fit: BoxFit.contain,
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
                  isWinningHand: isWinning,
                  imageSize: scannerState.imageSize,
                  fit: scannerState.isGalleryMode ? BoxFit.contain : BoxFit.cover,
                ),
              ),
            ),

          // Top Status Pill (Shows detection tile count & inference time)
          Positioned(
            top: 16,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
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
                              ? (isWinning ? AppColors.emerald : AppColors.cyan)
                              : (_isAutoScanActive ? AppColors.emerald : AppColors.amber),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        scannerState.result != null
                            ? '${scannerState.result!.detections.length} Ubin Terdeteksi • ${scannerState.result!.inferenceMs.round()} ms'
                            : (scannerState.isGalleryMode
                                ? 'Mode Demo Galeri'
                                : (_isAutoScanActive
                                    ? 'Auto-Scan Aktif (Tiap 2 dtk)'
                                    : (_isCameraInitialized
                                        ? 'Kamera Aktif • Siap Memindai'
                                        : 'Mode Standby / Galeri'))),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (scannerState.isGalleryMode) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      _stopAutoScan();
                      ref.read(scannerProvider.notifier).returnToCameraView();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.cyan,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.videocam, size: 14, color: Colors.black),
                          SizedBox(width: 4),
                          Text(
                            'Kembali ke Kamera',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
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

          // Floating Win Banner (High-contrast Emerald banner when isWinningHand == true)
          if (isWinning)
            Positioned(
              left: 20,
              right: 20,
              bottom: 96,
              child: GestureDetector(
                onTap: _showScoreDetail,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.emerald,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emerald.withValues(alpha: 0.4),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Colors.black, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'MENANG! Total ${scannerState.result!.scoring.totalFan} Fan • Ketuk untuk Rincian',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, color: Colors.black, size: 16),
                    ],
                  ),
                ),
              ),
            ),

          // Bottom Control Action Bar
          Positioned(
            left: 20,
            right: 20,
            bottom: 30,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (scannerState.result != null && !isWinning)
                  ElevatedButton.icon(
                    onPressed: _showScoreDetail,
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
                if (scannerState.result != null && !isWinning)
                  const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
