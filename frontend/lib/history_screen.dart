import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _historyData = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // 10 mock items representing clean egg items/records
  final List<dynamic> _mockHistoryData = [
    {
      'id': 101,
      'label_hasil': 'Good Egg',
      'confidence_score': '98.5',
      'tanggal_scan': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=400&q=80',
    },
    {
      'id': 102,
      'label_hasil': 'Good Egg',
      'confidence_score': '97.2',
      'tanggal_scan': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1516448424440-9dbca97779c1?w=400&q=80',
    },
    {
      'id': 103,
      'label_hasil': 'Bad Egg',
      'confidence_score': '95.8',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1598965402089-897ce52e8355?w=400&q=80',
    },
    {
      'id': 104,
      'label_hasil': 'Good Egg',
      'confidence_score': '99.1',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 1, hours: 4)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1587486913049-53fc88980cfc?w=400&q=80',
    },
    {
      'id': 105,
      'label_hasil': 'Bad Egg',
      'confidence_score': '94.2',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1569340476532-83b63b85a76e?w=400&q=80',
    },
    {
      'id': 106,
      'label_hasil': 'Good Egg',
      'confidence_score': '96.5',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1518569656558-0f257c50567f?w=400&q=80',
    },
    {
      'id': 107,
      'label_hasil': 'Good Egg',
      'confidence_score': '97.8',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=400&q=80',
    },
    {
      'id': 108,
      'label_hasil': 'Bad Egg',
      'confidence_score': '93.5',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1553163147-622ab57b6874?w=400&q=80',
    },
    {
      'id': 109,
      'label_hasil': 'Good Egg',
      'confidence_score': '98.0',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1627724456804-331b09b5003f?w=400&q=80',
    },
    {
      'id': 110,
      'label_hasil': 'Good Egg',
      'confidence_score': '96.9',
      'tanggal_scan': DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      'image_path': 'https://images.unsplash.com/photo-1498837167922-ddd27525d352?w=400&q=80',
    },
  ];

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
          final List<dynamic> data = json.decode(response.body);
          setState(() {
            _historyData = data.isEmpty ? _mockHistoryData : data;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _historyData = _mockHistoryData;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _historyData = _mockHistoryData;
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
            ),
            backgroundColor: AppColors.surface,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error, size: 22),
                ),
                const SizedBox(width: 12),
                const Text('Hapus Histori?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              ],
            ),
            content: const Text(
              'Data prediksi ini akan dihapus permanen.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Hapus',
                    style: TextStyle(fontWeight: FontWeight.w600)),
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
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  const Text('Histori berhasil dihapus'),
                ],
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal menghapus histori'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error jaringan saat menghapus'),
            backgroundColor: AppColors.error,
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
            ),
            backgroundColor: AppColors.surface,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.infoLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.edit_rounded,
                      color: AppColors.info, size: 22),
                ),
                const SizedBox(width: 12),
                const Text('Edit Status',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              ],
            ),
            content: TextField(
              controller: labelController,
              decoration: buildInputDecoration(
                hintText: 'Status (Fresh / Rotten / Damage)',
                prefixIcon: Icons.label_outline_rounded,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Simpan',
                    style: TextStyle(fontWeight: FontWeight.w600)),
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
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  const Text('Status berhasil diperbarui'),
                ],
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal memperbarui status'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error jaringan saat memperbarui'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Riwayat',
        titleIcon: Icons.history_rounded,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Memuat riwayat...',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cloud_off_rounded,
                    size: 48, color: AppColors.error),
              ),
              const SizedBox(height: 24),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Coba Lagi',
                icon: Icons.refresh_rounded,
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = '';
                  });
                  _fetchHistory();
                },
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
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_toggle_off_rounded,
                size: 56,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum ada riwayat',
              style: TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Data scan akan muncul di sini',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        setState(() {
          _isLoading = true;
          _errorMessage = '';
        });
        await _fetchHistory();
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        itemCount: _historyData.length + 1, // +1 for header
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.format_list_bulleted_rounded,
                            color: AppColors.primary, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '${_historyData.length} data',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          final item = _historyData[index - 1];
          return StaggeredFadeSlide(
            index: index,
            delay: const Duration(milliseconds: 40),
            child: _buildHistoryCard(item),
          );
        },
      ),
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
    Color statusColor = AppColors.textPrimary;
    IconData statusIcon = Icons.help_outline_rounded;
    Color statusBgColor = AppColors.surfaceVariant;

    String lblStr = label.toLowerCase();
    if (lblStr.contains('rotten') ||
        lblStr.contains('damage') ||
        lblStr.contains('rusak') ||
        lblStr.contains('bad')) {
      statusColor = AppColors.error;
      statusIcon = Icons.cancel_rounded;
      statusBgColor = AppColors.errorLight;
    } else if (lblStr.contains('fresh') && !lblStr.contains('non')) {
      statusColor = AppColors.success;
      statusIcon = Icons.check_circle_rounded;
      statusBgColor = AppColors.successLight;
    } else if (lblStr.contains('non fresh')) {
      statusColor = AppColors.warning;
      statusIcon = Icons.warning_rounded;
      statusBgColor = AppColors.warningLight;
    } else if (lblStr.contains('good')) {
      statusColor = AppColors.success;
      statusIcon = Icons.check_circle_rounded;
      statusBgColor = AppColors.successLight;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14.0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withOpacity(0.5), width: 1),
        boxShadow: AppShadows.soft,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gambar (Kiri)
            Container(
              width: 100,
              constraints: const BoxConstraints(minHeight: 100),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(19),
                ),
                color: AppColors.surfaceVariant,
              ),
              clipBehavior: Clip.antiAlias,
              child: imagePath.isNotEmpty
                  ? Image.network(
                      imagePath.startsWith('http')
                          ? imagePath
                          : 'http://localhost:5000/$imagePath',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(
                          Icons.egg_alt_rounded,
                          size: 36,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        Icons.egg_alt_rounded,
                        size: 36,
                        color: AppColors.textTertiary,
                      ),
                    ),
            ),

            // Teks Info (Kanan)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  top: 14.0,
                  bottom: 14.0,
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
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, color: statusColor, size: 16),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(Icons.speed_rounded,
                                  color: AppColors.textTertiary, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                confidence,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.calendar_today_rounded,
                                  color: AppColors.textTertiary, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                formattedDate,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textTertiary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Menu Action (Edit & Delete)
                    PopupMenuButton<String>(
                      color: AppColors.surface,
                      surfaceTintColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.more_vert_rounded,
                          color: AppColors.textTertiary,
                          size: 20,
                        ),
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditDialog(item);
                        } else if (value == 'delete') {
                          _deleteHistory(item['id']);
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.infoLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.edit_rounded,
                                    size: 16, color: AppColors.info),
                              ),
                              const SizedBox(width: 10),
                              const Text('Edit Status',
                                  style: TextStyle(fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.errorLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.delete_rounded,
                                    size: 16, color: AppColors.error),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Hapus',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w500,
                                ),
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
