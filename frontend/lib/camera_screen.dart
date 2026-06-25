import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:typed_data';
import 'upload_photo_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0; // 0 = belakang, 1 = depan
  bool _isInitialized = false;
  bool _isTakingPicture = false;
  FlashMode _flashMode = FlashMode.off;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCameraController(_cameras[_selectedCameraIndex]);
    }
  }

  // ─── Inisialisasi semua kamera yang tersedia ────────────────────────────────
  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _errorMessage = 'Tidak ada kamera yang tersedia.');
        return;
      }
      // Cari kamera belakang sebagai default
      final backIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _selectedCameraIndex = backIndex >= 0 ? backIndex : 0;
      await _initCameraController(_cameras[_selectedCameraIndex]);
    } catch (e) {
      setState(() => _errorMessage = 'Gagal membuka kamera: $e');
    }
  }

  // ─── Inisialisasi controller untuk kamera tertentu ─────────────────────────
  Future<void> _initCameraController(CameraDescription camera) async {
    final oldController = _controller;
    if (oldController != null) {
      await oldController.dispose();
    }

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _controller = controller;

    try {
      await controller.initialize();
      await controller.setFlashMode(_flashMode);
      if (mounted) setState(() => _isInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Kamera error: $e');
    }
  }

  // ─── Toggle kamera depan/belakang ─────────────────────────────────────────
  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _isInitialized = false);
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _initCameraController(_cameras[_selectedCameraIndex]);
  }

  // ─── Toggle flash ──────────────────────────────────────────────────────────
  Future<void> _toggleFlash() async {
    if (_controller == null) return;
    final nextMode = _flashMode == FlashMode.off ? FlashMode.torch : FlashMode.off;
    await _controller!.setFlashMode(nextMode);
    setState(() => _flashMode = nextMode);
  }

  // ─── Ambil foto ────────────────────────────────────────────────────────────
  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_isTakingPicture) return;

    setState(() => _isTakingPicture = true);

    try {
      final file = await _controller!.takePicture();
      final Uint8List bytes = await file.readAsBytes();

      if (!mounted) return;

      // Navigasi ke UploadPhotoScreen dengan bytes foto
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => UploadPhotoScreen(
            initialImageBytes: bytes,
            initialImageName: 'camera_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil foto: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTakingPicture = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Camera Preview ──────────────────────────────────────────────
            _buildCameraPreview(),

            // ── Overlay UI ──────────────────────────────────────────────────
            Column(
              children: [
                // Top bar
                _buildTopBar(),
                const Spacer(),
                // Frame guide
                _buildScanFrame(),
                const Spacer(),
                // Bottom controls
                _buildBottomControls(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Camera preview atau state loading/error ─────────────────────────────────
  Widget _buildCameraPreview() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 64),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    return CameraPreview(_controller!);
  }

  // ── Top bar: back & flash ───────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Tombol kembali
          _circleButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.pop(context),
          ),
          // Label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.egg_alt, color: Colors.amber, size: 18),
                SizedBox(width: 6),
                Text(
                  'Foto Telur',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Tombol flash
          _circleButton(
            icon: _flashMode == FlashMode.off
                ? Icons.flash_off_rounded
                : Icons.flash_on_rounded,
            onTap: _toggleFlash,
            active: _flashMode != FlashMode.off,
          ),
        ],
      ),
    );
  }

  // ── Frame panduan scan telur ────────────────────────────────────────────────
  Widget _buildScanFrame() {
    return Center(
      child: Container(
        width: 260,
        height: 260,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF6366F1), width: 0),
        ),
        child: Stack(
          children: [
            // Petunjuk teks
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Arahkan ke telur',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            // Pojok kiri atas
            _frameCorner(top: true, left: true),
            _frameCorner(top: true, left: false),
            _frameCorner(top: false, left: true),
            _frameCorner(top: false, left: false),
          ],
        ),
      ),
    );
  }

  Widget _frameCorner({required bool top, required bool left}) {
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: left ? 0 : null,
      right: left ? null : 0,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border(
            top: top ? const BorderSide(color: Color(0xFF6366F1), width: 3) : BorderSide.none,
            bottom: !top ? const BorderSide(color: Color(0xFF6366F1), width: 3) : BorderSide.none,
            left: left ? const BorderSide(color: Color(0xFF6366F1), width: 3) : BorderSide.none,
            right: !left ? const BorderSide(color: Color(0xFF6366F1), width: 3) : BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ── Bottom controls: galeri | shutter | switch cam ─────────────────────────
  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Placeholder / Galeri (opsional di masa depan)
          const SizedBox(width: 56),

          // Tombol Shutter (tengah)
          GestureDetector(
            onTap: _isTakingPicture ? null : _takePicture,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _isTakingPicture ? 64 : 72,
              height: _isTakingPicture ? 64 : 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: const Color(0xFF6366F1),
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: _isTakingPicture
                  ? const Padding(
                      padding: EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        color: Color(0xFF6366F1),
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_rounded,
                      color: Color(0xFF6366F1),
                      size: 30,
                    ),
            ),
          ),

          // Tombol switch kamera (kanan)
          _cameras.length > 1
              ? _circleButton(
                  icon: Icons.flip_camera_ios_rounded,
                  onTap: _switchCamera,
                )
              : const SizedBox(width: 56),
        ],
      ),
    );
  }

  // ── Helper: tombol lingkaran ────────────────────────────────────────────────
  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? const Color(0xFF6366F1).withValues(alpha: 0.85)
              : Colors.black.withValues(alpha: 0.45),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
