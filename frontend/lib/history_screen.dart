import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _historyData = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    try {
      const String apiUrl = 'http://localhost:5000/api/history';
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _historyData = json.decode(response.body);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage =
                'Gagal memuat histori (Status: ${response.statusCode})';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Network error. Pastikan backend di localhost:5000 menyala.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteHistory(int id) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
            ),
            backgroundColor: Colors.white,
            title: const Text('Hapus Histori?', style: TextStyle(fontWeight: FontWeight.bold)),
            content: const Text('Data prediksi ini akan dihapus permanen.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF6B7280))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final response = await http.delete(
        Uri.parse('http://localhost:5000/api/history/$id'),
      );
      if (response.statusCode == 200) {
        setState(() {
          _historyData.removeWhere((item) => item['id'] == id);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Histori berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal menghapus histori'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error jaringan saat menghapus'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showEditDialog(dynamic item) async {
    TextEditingController labelController = TextEditingController(
      text: item['label_hasil'],
    );

    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
            ),
            backgroundColor: Colors.white,
            title: const Text('Edit Status', style: TextStyle(fontWeight: FontWeight.bold)),
            content: TextField(
              controller: labelController,
              decoration: InputDecoration(
                labelText: 'Status (Fresh / Rotten / Damage)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF6B7280))),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Simpan',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    String newLabel = labelController.text.trim();
    if (newLabel.isEmpty) return;

    int id = item['id'];

    try {
      final response = await http.put(
        Uri.parse('http://localhost:5000/api/history/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'label_hasil': newLabel}),
      );

      if (response.statusCode == 200) {
        setState(() {
          int index = _historyData.indexWhere((element) => element['id'] == id);
          if (index != -1) {
            _historyData[index]['label_hasil'] = newLabel;
          }
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Status berhasil diperbarui'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal memperbarui status'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error jaringan saat memperbarui'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1F2937),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.egg_alt, color: Colors.amber, size: 24),
            const SizedBox(width: 8),
            const Text(
              'History',
              style: TextStyle(
                color: Color(0xFF1F2937),
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 64, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = '';
                  });
                  _fetchHistory();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Coba Lagi',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_historyData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_toggle_off,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada riwayat',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      itemCount: _historyData.length,
      itemBuilder: (context, index) {
        final item = _historyData[index];
        return _buildHistoryCard(item);
      },
    );
  }

  Widget _buildHistoryCard(dynamic item) {
    // Format tanggal
    String formattedDate = '';
    if (item['tanggal_scan'] != null) {
      try {
        DateTime date = DateTime.parse(item['tanggal_scan']);
        String day = date.day.toString().padLeft(2, '0');
        String month = date.month.toString().padLeft(2, '0');
        String year = date.year.toString();
        formattedDate = '$day-$month-$year';
      } catch (e) {
        formattedDate = item['tanggal_scan'].toString();
      }
    }

    String confidence = item['confidence_score'] != null
        ? '${item['confidence_score']}%'
        : '0%';
    String label = item['label_hasil'] ?? 'Unknown';
    String imagePath = item['image_path'] ?? '';

    // Tentukan Warna & Icon berdasarkan status
    Color statusColor = const Color(0xFF1F2937);
    IconData statusIcon = Icons.help_outline;

    String lblStr = label.toLowerCase();
    if (lblStr.contains('rotten') ||
        lblStr.contains('damage') ||
        lblStr.contains('rusak')) {
      statusColor = Colors.redAccent;
      statusIcon = Icons.cancel; // Icon Silang merah
    } else if (lblStr.contains('fresh') && !lblStr.contains('non')) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle; // Icon Centang hijau
    } else if (lblStr.contains('non fresh')) {
      statusColor = Colors.orange;
      statusIcon = Icons.warning; // Icon Peringatan oranye
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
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
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gambar (Kiri)
            Container(
              width: 100,
              constraints: const BoxConstraints(minHeight: 100),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(22),
                ),
                color: Color(0xFFF9FAFB),
              ),
              clipBehavior: Clip.antiAlias,
              child: imagePath.isNotEmpty
                  ? Image.network(
                      imagePath.startsWith('http')
                          ? imagePath
                          : 'http://localhost:5000/$imagePath',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _CrossPainter()),
                          ),
                        ],
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _CrossPainter()),
                        ),
                      ],
                    ),
            ),

            // Garis pembatas
            Container(width: 1.5, color: const Color(0xFFE5E7EB)),

            // Teks Info (Kanan)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  top: 12.0,
                  bottom: 12.0,
                  right: 4.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Icon(statusIcon, color: statusColor, size: 20),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            confidence,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Menu Action (Edit & Delete)
                    PopupMenuButton<String>(
                      color: Colors.white,
                      surfaceTintColor: Colors.white,
                      icon: const Icon(
                        Icons.more_vert,
                        color: Color.fromARGB(255, 185, 172, 172),
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditDialog(item);
                        } else if (value == 'delete') {
                          _deleteHistory(item['id']);
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 18, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('Edit Status'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 18, color: Colors.red),
                              SizedBox(width: 8),
                              Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9CA3AF)
      ..strokeWidth = 1;

    canvas.drawLine(const Offset(0, 0), Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
