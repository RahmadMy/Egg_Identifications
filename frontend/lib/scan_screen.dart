import 'package:flutter/material.dart';
import 'camera_screen.dart';
import 'upload_photo_screen.dart';
import 'app_theme.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen>
    with TickerProviderStateMixin {

  // Animasi scanning line
  late AnimationController _scanAnimController;
  late Animation<double> _scanAnim;

  // Pulse animation for the camera icon
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _scanAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scanAnim = Tween<double>(begin: 0.05, end: 0.95).animate(
      CurvedAnimation(parent: _scanAnimController, curve: Curves.easeInOut),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanAnimController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (!mounted) return;
    Navigator.push(
      context,
      SmoothPageRoute(page: const CameraScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Ambil Foto',
        titleIcon: Icons.camera_alt_rounded,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Viewfinder Area ────────────────────────────────────────────
              Expanded(
                child: StaggeredFadeSlide(
                  index: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.6),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.15),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        // Background gradient
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment.center,
                                radius: 0.9,
                                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                              ),
                            ),
                          ),
                        ),

                        // Camera icon + text
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _pulseAnim,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _pulseAnim.value,
                                    child: child,
                                  );
                                },
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primary.withOpacity(0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.egg_alt_rounded,
                                    size: 44,
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Arahkan kamera ke telur',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pastikan telur terlihat jelas',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.35),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ── Scanning line animation ──────────────────────────────
                        AnimatedBuilder(
                          animation: _scanAnim,
                          builder: (context, _) {
                            return Positioned(
                              top: null,
                              left: 24,
                              right: 24,
                              bottom: null,
                              child: FractionalTranslation(
                                translation: Offset(
                                  0,
                                  _scanAnim.value * 15 - 0.5,
                                ),
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        AppColors.primary.withOpacity(0.7),
                                        Colors.transparent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withOpacity(0.3),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        // ── Frame corners ──────────────────────────────────────
                        Positioned(
                          top: 24,
                          left: 24,
                          child: _buildCorner(top: true, left: true),
                        ),
                        Positioned(
                          top: 24,
                          right: 24,
                          child: _buildCorner(top: true, left: false),
                        ),
                        Positioned(
                          bottom: 24,
                          left: 24,
                          child: _buildCorner(top: false, left: true),
                        ),
                        Positioned(
                          bottom: 24,
                          right: 24,
                          child: _buildCorner(top: false, left: false),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Tip box ──────────────────────────────────────────────────
              StaggeredFadeSlide(
                index: 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Gunakan cahaya yang cukup untuk hasil terbaik',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Tombol Ambil Foto ─────────────────────────────────────────
              StaggeredFadeSlide(
                index: 2,
                child: PrimaryButton(
                  label: 'Ambil Foto',
                  icon: Icons.camera_alt_rounded,
                  onPressed: _takePhoto,
                ),
              ),
              const SizedBox(height: 12),

              // ── Tombol Upload dari Galeri ─────────────────────────────────
              StaggeredFadeSlide(
                index: 3,
                child: SecondaryButton(
                  label: 'Upload dari Galeri',
                  icon: Icons.photo_library_outlined,
                  onPressed: () {
                    Navigator.push(
                      context,
                      SmoothPageRoute(page: const UploadPhotoScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCorner({required bool top, required bool left}) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? const BorderSide(color: AppColors.primary, width: 3)
              : BorderSide.none,
          bottom: !top
              ? const BorderSide(color: AppColors.primary, width: 3)
              : BorderSide.none,
          left: left
              ? const BorderSide(color: AppColors.primary, width: 3)
              : BorderSide.none,
          right: !left
              ? const BorderSide(color: AppColors.primary, width: 3)
              : BorderSide.none,
        ),
      ),
    );
  }
}
