import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/hand_validation_status.dart';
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
              Icon(Icons.settings, color: AppColors.primary),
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
                  labelStyle: TextStyle(color: AppColors.primary),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppColors.primary),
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
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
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

  void _showHistorySheet() {
    _stopAutoScan();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Consumer(
          builder: (context, ref, child) {
            final history = ref.watch(scanHistoryProvider);

            return Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Row(
                      children: [
                        Icon(Icons.history, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text(
                          'Riwayat Skor Sesi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (history.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Belum ada riwayat pemindaian pada sesi ini.',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: history.length,
                        separatorBuilder: (context, index) => const Divider(color: AppColors.border),
                        itemBuilder: (context, index) {
                          final item = history[index];
                          final timeStr =
                              '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}:${item.timestamp.second.toString().padLeft(2, '0')}';
                          final isWin = item.scoring.isWinningHand;
                          final statusColor = isWin
                              ? AppColors.emerald
                              : (item.scoring.status == HandValidationStatus.incompleteHand
                                  ? AppColors.amber
                                  : AppColors.rose);

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: statusColor, width: 1),
                                  ),
                                  child: Text(
                                    isWin
                                        ? 'MENANG (${item.scoring.totalFan} Fan)'
                                        : item.scoring.status.value.toUpperCase(),
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  timeStr,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '${item.tileCount} Ubin • ${item.scoring.summaryExplanation}',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
            icon: const Icon(Icons.history, color: AppColors.primary),
            tooltip: 'Riwayat Skor Sesi',
            onPressed: _showHistorySheet,
          ),
          IconButton(
            icon: Icon(
              _isAutoScanActive ? Icons.sync : Icons.sync_disabled,
              color: _isAutoScanActive ? AppColors.emerald : AppColors.textSecondary,
            ),
            tooltip: _isAutoScanActive ? 'Auto-Scan Aktif' : 'Auto-Scan Mati',
            onPressed: _toggleAutoScan,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: AppColors.primary),
            tooltip: 'Pengaturan Server URL',
            onPressed: _openServerSettingsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.photo_library, color: AppColors.primary),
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
                                  color: AppColors.primary.withValues(alpha: 0.6),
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
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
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
                  scoring: scannerState.result!.scoring,
                  imageSize: scannerState.imageSize,
                  fit: scannerState.isGalleryMode ? BoxFit.contain : BoxFit.cover,
                ),
              ),
            ),

          // Top Non-Blocking Area (Status Pill + Beginner Tips / Error Banner)
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: scannerState.result != null
                                ? (isWinning ? AppColors.emerald : AppColors.softEmerald)
                                : AppColors.softEmerald,
                          ),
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
                                    ? (isWinning ? AppColors.emerald : AppColors.amber)
                                    : (_isAutoScanActive ? AppColors.emerald : AppColors.amber),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                scannerState.result != null
                                    ? '${scannerState.result!.detections.length} Ubin • ${scannerState.result!.inferenceMs.round()} ms'
                                    : (scannerState.isGalleryMode
                                        ? 'Mode Galeri'
                                        : (_isAutoScanActive
                                            ? 'Auto-Scan Aktif (2 dtk)'
                                            : (_isCameraInitialized
                                                ? 'Kamera Aktif • Siap Memindai'
                                                : 'Mode Standby / Galeri'))),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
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
                            color: AppColors.darkSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.videocam, size: 14, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'Kamera',
                                style: TextStyle(
                                  color: Colors.white,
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
                if (scannerState.status == ScannerStatus.error) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.rose.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      scannerState.errorMessage ?? 'Gagal melakukan inferensi',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ] else if (scannerState.result != null &&
                    scannerState.result!.scoring.summaryExplanation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    key: const Key('beginner_tips_banner'),
                    onTap: _showScoreDetail,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: isWinning
                            ? AppColors.emerald.withValues(alpha: 0.94)
                            : AppColors.darkSurface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isWinning ? Colors.white.withValues(alpha: 0.4) : AppColors.amber,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isWinning ? Icons.emoji_events : Icons.lightbulb_outline,
                            color: isWinning ? Colors.white : AppColors.amber,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              scannerState.result!.scoring.summaryExplanation,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Analyzing Loading Indicator (Bottom/Top Pill style, keeping center unobstructed)
          if (scannerState.status == ScannerStatus.analyzing)
            Positioned(
              left: 24,
              right: 24,
              bottom: 96,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.darkSurface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Menganalisis Ubin & Skor...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Bottom Control Action Bar: [Tombol Pindai (Kiri)] + [Total Skor Badge (Kanan)]
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      key: const Key('scan_action_button'),
                      onPressed: scannerState.status == ScannerStatus.analyzing
                          ? null
                          : (scannerState.isGalleryMode && scannerState.imageBytes != null
                              ? () {
                                  ref.read(scannerProvider.notifier).analyzeImageBytes(
                                        scannerState.imageBytes!,
                                        isGalleryMode: true,
                                      );
                                }
                              : _captureAndScan),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(
                        scannerState.isGalleryMode && scannerState.imageBytes != null
                            ? Icons.sync
                            : Icons.qr_code_scanner,
                      ),
                      label: Text(
                        scannerState.isGalleryMode && scannerState.imageBytes != null
                            ? 'Pindai Foto Ini'
                            : 'Pindai Ubin',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('total_score_badge'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: scannerState.result != null
                        ? _showScoreDetail
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Pindai ubin terlebih dahulu untuk melihat rincian skor.'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: isWinning
                            ? AppColors.emerald
                            : AppColors.darkSurface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: scannerState.result == null
                              ? AppColors.border.withValues(alpha: 0.4)
                              : (isWinning ? Colors.white.withValues(alpha: 0.6) : AppColors.amber),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isWinning ? Icons.emoji_events : Icons.analytics_outlined,
                            color: isWinning
                                ? Colors.white
                                : (scannerState.result != null ? AppColors.amber : Colors.white60),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Skor',
                                style: TextStyle(
                                  color: isWinning ? Colors.white70 : Colors.white60,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${scannerState.result?.scoring.totalFan ?? 0} Fan',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
