import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'app_theme.dart';

class ModelScreen extends StatefulWidget {
  const ModelScreen({super.key});

  @override
  State<ModelScreen> createState() => _ModelScreenState();
}

class _ModelScreenState extends State<ModelScreen> {
  List<dynamic> _models = [];
  int _selectedModelIndex = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchModels();
  }

  Future<void> _fetchModels() async {
    try {
      const String apiUrl = 'http://localhost:5000/api/models';
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (mounted) {
          setState(() {
            if (data.isNotEmpty) {
              _models = [data.last];
            } else {
              _models = [_getDefaultModels().last];
            }
            _selectedModelIndex = 0;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _models = [_getDefaultModels().last];
            _selectedModelIndex = 0;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _models = [_getDefaultModels().last];
          _selectedModelIndex = 0;
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> _getDefaultModels() {
    return [
      {
        'id': 1,
        'name_model': 'EGG V1',
        'akurasi': 0.82,
        'precision': 0.80,
        'recall': 0.84,
        'last_update': '2024-05-02T00:00:00.000Z',
        'status': 'Model Sebelumnya',
        'dataset': '5,000 Gambar Telur',
        'inferenceTime': '120 ms',
      },
      {
        'id': 2,
        'name_model': 'EGG V2',
        'akurasi': 0.94,
        'precision': 0.92,
        'recall': 0.91,
        'last_update': '2026-06-18T00:00:00.000Z',
        'status': 'Model Terbaru (Aktif)',
        'dataset': '25,000 Gambar Telur',
        'inferenceTime': '45 ms',
      }
    ];
  }

  String _formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return 'Tidak Diketahui';
    try {
      final dateTime = DateTime.parse(rawDate);
      final months = [
        'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}';
    } catch (e) {
      return rawDate;
    }
  }

  List<double> _generateHistory(double finalVal, bool isAccuracy) {
    // Generate 6 epochs leading up to the final accuracy/precision score
    final diff = isAccuracy ? 0.06 : 0.05;
    return [
      (finalVal - diff * 5).clamp(0.1, 1.0),
      (finalVal - diff * 4).clamp(0.1, 1.0),
      (finalVal - diff * 3).clamp(0.1, 1.0),
      (finalVal - diff * 2).clamp(0.1, 1.0),
      (finalVal - diff).clamp(0.1, 1.0),
      finalVal,
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: buildPremiumAppBar(
          context: context,
          title: 'Model',
          titleIcon: Icons.egg_alt_rounded,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final currentModel = _models[_selectedModelIndex];
    final String name = currentModel['name_model'] ?? 'Unknown Model';
    final double accuracy = double.tryParse(currentModel['akurasi']?.toString() ?? '0.0') ?? 0.0;
    final double precision = double.tryParse(currentModel['precision']?.toString() ?? '0.0') ?? 0.0;
    final double recall = double.tryParse(currentModel['recall']?.toString() ?? '0.0') ?? 0.0;
    final String dateString = _formatDate(currentModel['last_update']);

    // Check custom fields or default values
    final String status = currentModel['status'] ?? 
        (_selectedModelIndex == _models.length - 1 ? 'Model Terbaru (Aktif)' : 'Model Backup');
    final String dataset = currentModel['dataset'] ?? 
        (name.contains('V2') || accuracy > 0.9 ? '25,000 Gambar Telur' : '5,000 Gambar Telur');
    final String inferenceTime = currentModel['inferenceTime'] ?? 
        (name.contains('V2') || accuracy > 0.9 ? '45 ms' : '120 ms');

    final accuracyHistory = _generateHistory(accuracy, true);
    final precisionHistory = _generateHistory(precision, false);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Model',
        titleIcon: Icons.egg_alt_rounded,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Active Model Card with details
              StaggeredFadeSlide(
                index: 0,
                child: _buildModelInfoCard(name, status, dataset, inferenceTime),
              ),
              const SizedBox(height: 24),

              // 2. Metric: Precision
              StaggeredFadeSlide(
                index: 1,
                child: _buildMetricChartCard(
                  title: 'Precision',
                  value: precision,
                  history: precisionHistory,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 20),

              // 3. Metric: Accuracy
              StaggeredFadeSlide(
                index: 2,
                child: _buildMetricChartCard(
                  title: 'Accuracy',
                  value: accuracy,
                  history: accuracyHistory,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 24),

              // 4. Additional Metrics (Recall & Last Update)
              StaggeredFadeSlide(
                index: 3,
                child: _buildAdditionalMetricsCard(recall, dateString),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicSwitcher() {
    return Container(
      height: 55,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _models.length,
        itemBuilder: (context, index) {
          final model = _models[index];
          final isSelected = index == _selectedModelIndex;
          final name = model['name_model'] ?? 'Model ${index + 1}';
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedModelIndex = index;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                gradient: isSelected ? AppColors.primaryGradient : null,
                color: isSelected ? null : AppColors.surface,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected ? Colors.transparent : AppColors.border,
                  width: 1,
                ),
                boxShadow: isSelected ? AppShadows.glow(AppColors.primary) : null,
              ),
              child: Center(
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.auto_awesome_rounded : Icons.history_rounded,
                      size: 16,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      name,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildModelInfoCard(String name, String status, String dataset, String inferenceTime) {
    final bool isActive = status.contains('Aktif') || _selectedModelIndex == _models.length - 1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 1),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  name,
                  key: ValueKey<String>(name),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.successLight : AppColors.warningLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (isActive ? AppColors.success : AppColors.warning).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    if (isActive)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                    Text(
                      isActive ? 'Active' : 'Backup',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isActive ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            status,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Model Convolutional Neural Network (CNN) yang terintegrasi dengan klasifikasi Support Vector Machine (SVM). Model ini dilatih secara khusus untuk mendeteksi kesegaran dan kelayakan telur secara instan melalui ekstraksi fitur gambar dengan presisi tinggi.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const Divider(height: 28, thickness: 1, color: AppColors.borderLight),
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.storage_rounded,
                  label: 'Dataset',
                  value: dataset,
                ),
              ),
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.speed_rounded,
                  label: 'Inference',
                  value: inferenceTime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({required IconData icon, required String label, required String value}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textTertiary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricChartCard({
    required String title,
    required double value,
    required List<double> history,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 1),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      '${(value * 100).toStringAsFixed(0)}',
                      key: ValueKey<double>(value),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ),
                  Text(
                    '%',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Line Chart visualization using CustomPaint
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: MetricChartPainter(
                dataPoints: history,
                lineColor: color,
                fillColor: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalMetricsCard(double recall, String dateString) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 1),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.track_changes_rounded, color: AppColors.primary, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Recall',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  '${(recall * 100).toStringAsFixed(1)}%',
                  key: ValueKey<double>(recall),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: AppColors.borderLight),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.update_rounded, color: AppColors.primary, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Last Update',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  dateString,
                  key: ValueKey<String>(dateString),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Custom painter to draw high-fidelity charts for metrics
class MetricChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final Color lineColor;
  final Color fillColor;

  MetricChartPainter({
    required this.dataPoints,
    required this.lineColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.isEmpty) return;

    final paintLine = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final paintFill = Paint()..style = PaintingStyle.fill;

    // Draw horizontal and vertical grid lines
    final gridPaint = Paint()
      ..color = AppColors.borderLight
      ..strokeWidth = 1.5;

    int horizontalLines = 4;
    for (int i = 0; i <= horizontalLines; i++) {
      double y = size.height * (i / horizontalLines);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    int verticalLines = dataPoints.length - 1;
    for (int i = 0; i <= verticalLines; i++) {
      double x = size.width * (i / verticalLines);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final path = Path();
    final fillPath = Path();

    double stepX = size.width / (dataPoints.length - 1);
    List<Offset> points = [];

    for (int i = 0; i < dataPoints.length; i++) {
      double x = i * stepX;
      double y = 10 + (size.height - 20) * (1.0 - dataPoints[i]);
      points.add(Offset(x, y));
    }

    // Build the line paths with smooth cubic lines
    path.moveTo(points[0].dx, points[0].dy);
    fillPath.moveTo(points[0].dx, size.height);
    fillPath.lineTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      var p0 = points[i];
      var p1 = points[i + 1];

      var controlPoint1 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p0.dy);
      var controlPoint2 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p1.dy);

      path.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        p1.dx, p1.dy,
      );
      fillPath.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        p1.dx, p1.dy,
      );
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    // Fill the gradient under line chart
    paintFill.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        fillColor.withOpacity(0.3),
        fillColor.withOpacity(0.0),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, paintFill);
    canvas.drawPath(path, paintLine);

    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    final dotBgPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (var point in points) {
      canvas.drawCircle(point, 6, dotBgPaint);
      canvas.drawCircle(point, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
