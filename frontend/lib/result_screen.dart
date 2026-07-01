import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:math' as math;
import 'history_screen.dart';
import 'app_theme.dart';

class ResultScreen extends StatefulWidget {
  final String label;        // "Good Egg" or "Bad Egg"
  final double confidence;   // e.g. 95.23
  final double probGood;     // 0.0 - 100.0
  final double probBad;      // 0.0 - 100.0
  final Uint8List? imageBytes;

  const ResultScreen({
    super.key,
    required this.label,
    required this.confidence,
    required this.probGood,
    required this.probBad,
    this.imageBytes,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with TickerProviderStateMixin {
  bool get _isGood => widget.label.toLowerCase().contains('good');

  late AnimationController _entranceController;
  late Animation<double> _iconScale;
  late Animation<double> _counterAnim;

  // Confetti-like celebration for good results
  late AnimationController _celebrateController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );
    _counterAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.3, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _entranceController.forward();
    if (_isGood) {
      _celebrateController.forward();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _celebrateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor =
        _isGood ? AppColors.success : AppColors.error;
    final Color bgColor =
        _isGood ? AppColors.successLight : AppColors.errorLight;
    final IconData resultIcon =
        _isGood ? Icons.check_circle_rounded : Icons.cancel_rounded;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Hasil Prediksi',
        titleIcon: Icons.analytics_rounded,
      ),
      body: Stack(
        children: [
          // Celebration particles for good results
          if (_isGood)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _celebrateController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _CelebrationPainter(
                      progress: _celebrateController.value,
                    ),
                  );
                },
              ),
            ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Gambar Telur ────────────────────────────────────────────────
                  if (widget.imageBytes != null) ...[
                    StaggeredFadeSlide(
                      index: 0,
                      child: Container(
                        height: 220,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: primaryColor.withOpacity(0.3),
                            width: 2,
                          ),
                          boxShadow: AppShadows.glow(primaryColor.withOpacity(0.3)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(widget.imageBytes!, fit: BoxFit.cover),
                            // Gradient overlay at bottom
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 60,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.3),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // ── Hasil Label ─────────────────────────────────────────────────
                  StaggeredFadeSlide(
                    index: 1,
                    child: GlassCard(
                      padding: const EdgeInsets.all(32),
                      child: AnimatedBuilder(
                        animation: _entranceController,
                        builder: (context, _) {
                          return Column(
                            children: [
                              // Icon hasil with bounce animation
                              Transform.scale(
                                scale: _iconScale.value,
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: primaryColor.withOpacity(0.2),
                                        blurRadius: 20,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Icon(resultIcon, color: primaryColor, size: 52),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Label teks
                              Text(
                                widget.label,
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: primaryColor,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isGood
                                    ? 'Telur dalam kondisi baik ✓'
                                    : 'Telur tidak layak digunakan ✗',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Animated confidence counter
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 10),
                                decoration: BoxDecoration(
                                  color: bgColor,
                                  borderRadius: BorderRadius.circular(50),
                                  border: Border.all(
                                      color: primaryColor.withOpacity(0.25), width: 1.5),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.speed_rounded, color: primaryColor, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Kepercayaan: ${(widget.confidence * _counterAnim.value).toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Probability Bars ─────────────────────────────────────────────
                  StaggeredFadeSlide(
                    index: 2,
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySurface,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.bar_chart_rounded,
                                    color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Detail Probabilitas',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          AnimatedBuilder(
                            animation: _counterAnim,
                            builder: (context, _) {
                              return Column(
                                children: [
                                  _buildProbBar(
                                    label: 'Good Egg',
                                    value: widget.probGood * _counterAnim.value,
                                    color: AppColors.success,
                                    icon: Icons.check_circle_outline_rounded,
                                  ),
                                  const SizedBox(height: 18),
                                  _buildProbBar(
                                    label: 'Bad Egg',
                                    value: widget.probBad * _counterAnim.value,
                                    color: AppColors.error,
                                    icon: Icons.cancel_outlined,
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Tombol Aksi ─────────────────────────────────────────────────
                  StaggeredFadeSlide(
                    index: 3,
                    child: PrimaryButton(
                      label: 'Lihat Riwayat',
                      icon: Icons.history_rounded,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          SmoothPageRoute(page: const HistoryScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  StaggeredFadeSlide(
                    index: 4,
                    child: SecondaryButton(
                      label: 'Scan Lagi',
                      icon: Icons.camera_alt_outlined,
                      onPressed: () {
                        int count = 0;
                        Navigator.popUntil(context, (_) => count++ >= 2);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProbBar({
    required String label,
    required double value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            Text(
              '${value.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: AppColors.surfaceVariant,
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: (value / 100).clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  colors: [color, color.withOpacity(0.7)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Celebration particles painter for good results
class _CelebrationPainter extends CustomPainter {
  final double progress;

  _CelebrationPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;

    final paint = Paint()..style = PaintingStyle.fill;
    final colors = [
      const Color(0xFF10B981),
      const Color(0xFF6366F1),
      const Color(0xFFF59E0B),
      const Color(0xFF3B82F6),
      const Color(0xFFEC4899),
    ];

    for (int i = 0; i < 15; i++) {
      final seed = i * 97.3;
      final angle = (seed / 360) * 2 * math.pi;
      final speed = 150 + (i % 3) * 80.0;
      final x = size.width / 2 + math.cos(angle) * speed * progress;
      final y = size.height * 0.3 + math.sin(angle) * speed * progress + 50 * progress * progress;
      final opacity = (1.0 - progress).clamp(0.0, 1.0);
      final radius = 3.0 + (i % 4);

      paint.color = colors[i % colors.length].withOpacity(opacity * 0.6);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
