import 'package:flutter/material.dart';

class ModelScreen extends StatefulWidget {
  const ModelScreen({super.key});

  @override
  State<ModelScreen> createState() => _ModelScreenState();
}

class _ModelScreenState extends State<ModelScreen> {
  // active model: false for EGG V1 (lalu), true for EGG V2 (terbaru)
  bool _isV2 = true;

  // Data for EGG V1
  final Map<String, dynamic> _v1Data = {
    'name': 'EGG V1',
    'status': 'Model Sebelumnya',
    'accuracy': 0.82,
    'precision': 0.80,
    'recall': 0.84,
    'lastUpdate': '2 Mei 2024',
    'dataset': '5,000 Gambar Telur',
    'inferenceTime': '120 ms',
    'precisionHistory': [0.55, 0.65, 0.70, 0.74, 0.78, 0.80],
    'accuracyHistory': [0.50, 0.62, 0.68, 0.75, 0.79, 0.82],
  };

  // Data for EGG V2
  final Map<String, dynamic> _v2Data = {
    'name': 'EGG V2',
    'status': 'Model Terbaru (Aktif)',
    'accuracy': 0.94,
    'precision': 0.92,
    'recall': 0.91,
    'lastUpdate': '18 Juni 2026',
    'dataset': '25,000 Gambar Telur',
    'inferenceTime': '45 ms',
    'precisionHistory': [0.60, 0.72, 0.78, 0.84, 0.89, 0.92],
    'accuracyHistory': [0.58, 0.70, 0.81, 0.87, 0.91, 0.94],
  };

  @override
  Widget build(BuildContext context) {
    final currentData = _isV2 ? _v2Data : _v1Data;
    final primaryColor = _isV2 ? const Color(0xFF6366F1) : const Color(0xFF4B5563);
    final accentColor = _isV2 ? const Color(0xFF8B5CF6) : const Color(0xFF9CA3AF);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.egg_alt, color: Colors.amber, size: 24),
            ),
            const SizedBox(width: 8),
            const Text(
              'Model',
              style: TextStyle(
                color: Color(0xFF1F2937),
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Creative Sliding Switcher
              _buildCreativeSwitcher(),
              const SizedBox(height: 24),

              // 2. Active Model Card with details
              _buildModelInfoCard(currentData, primaryColor, accentColor),
              const SizedBox(height: 24),

              // 3. Metric: Precision
              _buildMetricChartCard(
                title: 'Precision',
                value: currentData['precision'],
                history: List<double>.from(currentData['precisionHistory']),
                color: primaryColor,
              ),
              const SizedBox(height: 20),

              // 4. Metric: Accuracy
              _buildMetricChartCard(
                title: 'Accuracy',
                value: currentData['accuracy'],
                history: List<double>.from(currentData['accuracyHistory']),
                color: accentColor,
              ),
              const SizedBox(height: 24),

              // 5. Additional Metrics (Recall & Last Update)
              _buildAdditionalMetricsCard(currentData),
            ],
          ),
        ),
      ),
    );
  }

  // A premium glassmorphic/sliding pill switcher to swap models
  Widget _buildCreativeSwitcher() {
    return Container(
      height: 60,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Stack(
        children: [
          // Moving Indicator background
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: _isV2 ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Labels
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_isV2) {
                      setState(() {
                        _isV2 = false;
                      });
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 18,
                          color: _isV2 ? const Color(0xFF6B7280) : Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'EGG V1 (Lalu)',
                          style: TextStyle(
                            color: _isV2 ? const Color(0xFF4B5563) : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!_isV2) {
                      setState(() {
                        _isV2 = true;
                      });
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: _isV2 ? Colors.white : const Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'EGG V2 (Baru)',
                          style: TextStyle(
                            color: _isV2 ? Colors.white : const Color(0xFF4B5563),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModelInfoCard(Map<String, dynamic> data, Color primaryColor, Color accentColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                  data['name'],
                  key: ValueKey<String>(data['name']),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1F2937),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isV2 ? Colors.green.withOpacity(0.1) : Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isV2 ? Colors.green.withOpacity(0.3) : Colors.amber.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    if (_isV2)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    Text(
                      _isV2 ? 'Active' : 'Backup',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _isV2 ? Colors.green.shade700 : Colors.amber.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            data['status'],
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Divider(height: 28, thickness: 1, color: Color(0xFFE5E7EB)),
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.storage_rounded,
                  label: 'Dataset',
                  value: data['dataset'],
                ),
              ),
              Expanded(
                child: _buildInfoItem(
                  icon: Icons.speed_rounded,
                  label: 'Inference',
                  value: data['inferenceTime'],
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
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: const Color(0xFF4B5563)),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 13, color: Color(0xFF374151), fontWeight: FontWeight.bold),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Metric Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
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

  Widget _buildAdditionalMetricsCard(Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.track_changes_rounded, color: Color(0xFF6B7280), size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Recall',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  '${data['recall']}',
                  key: ValueKey<double>(data['recall']),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFE5E7EB)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.update_rounded, color: Color(0xFF6B7280), size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Last Update',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  data['lastUpdate'],
                  key: ValueKey<String>(data['lastUpdate']),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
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
      ..color = const Color(0xFFF3F4F6)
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
      // Map metric value (0.0 to 1.0) to chart height
      // Add padding at top and bottom to fit dots nicely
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

    // Draw interactive dot markers at each epoch point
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
