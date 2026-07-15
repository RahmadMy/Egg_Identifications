import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'app_theme.dart';
import 'user_session.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _historyData = [];
  bool _isLoading = true;
  String _errorMessage = '';

  static const String _baseUrl = 'http://127.0.0.1:5000';

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  // ─── Fetch history dari backend berdasarkan user yang login ──────────────
  Future<void> _fetchHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final int userId = UserSession.user?['id'] ?? 0;
      if (userId == 0) {
        setState(() {
          _errorMessage = 'Sesi pengguna tidak ditemukan.\nSilakan login ulang.';
          _isLoading = false;
        });
        return;
      }

      final response = await http
          .get(Uri.parse('$_baseUrl/api/history/user/$userId'))
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _historyData = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage =
              'Gagal memuat riwayat (${response.statusCode}).\nCoba lagi beberapa saat.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Tidak dapat terhubung ke server.\nPastikan backend berjalan di port 5000.';
        _isLoading = false;
      });
    }
  }

  // ─── Hapus satu history ──────────────────────────────────────────────────
  Future<void> _deleteHistory(int id) async {
    final bool confirm =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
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
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Hapus Riwayat?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ],
            ),
            content: const Text(
              'Data prediksi ini akan dihapus permanen dan tidak bisa dikembalikan.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(
                  'Batal',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Hapus',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final response = await http
          .delete(Uri.parse('$_baseUrl/api/history/$id'))
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _historyData.removeWhere((item) => item['id'] == id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text('Riwayat berhasil dihapus'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            margin: const EdgeInsets.all(16),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus riwayat'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error jaringan saat menghapus'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Riwayat Scan',
        titleIcon: Icons.history_rounded,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    // ── Loading ──────────────────────────────────────────────────────────────
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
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

    // ── Error ────────────────────────────────────────────────────────────────
    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: AppColors.errorLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: AppColors.error,
                ),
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
                onPressed: _fetchHistory,
              ),
            ],
          ),
        ),
      );
    }

    // ── Empty State ──────────────────────────────────────────────────────────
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
              'Hasil scan telur akan tampil di sini',
              style: TextStyle(fontSize: 14, color: AppColors.textTertiary),
            ),
          ],
        ),
      );
    }

    // ── List Data Asli dari Database ─────────────────────────────────────────
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchHistory,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        itemCount: _historyData.length + 1, // +1 untuk header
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
                        const Icon(
                          Icons.format_list_bulleted_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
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
    // ── Format tanggal ───────────────────────────────────────────────────────
    String formattedDate = '-';
    if (item['tanggal_scan'] != null) {
      try {
        final DateTime date = DateTime.parse(item['tanggal_scan'].toString());
        final String day = date.day.toString().padLeft(2, '0');
        final String month = date.month.toString().padLeft(2, '0');
        final String year = date.year.toString();
        final String hour = date.hour.toString().padLeft(2, '0');
        final String min = date.minute.toString().padLeft(2, '0');
        formattedDate = '$day/$month/$year  $hour:$min';
      } catch (_) {
        formattedDate = item['tanggal_scan'].toString();
      }
    }

    // ── Field dari DB ────────────────────────────────────────────────────────
    final String label = item['label_hasil']?.toString() ?? 'Unknown';
    final dynamic rawScore = item['confidence_score'];
    final double scoreValue =
        rawScore is num ? rawScore.toDouble() : double.tryParse(rawScore?.toString() ?? '0') ?? 0.0;
    final String confidence =
        '${scoreValue >= 1 ? scoreValue.toStringAsFixed(1) : (scoreValue * 100).toStringAsFixed(1)}%';

    // image_patch = nama file (disimpan di folder public/uploads backend)
    final String imagePatch = item['image_patch']?.toString() ?? '';
    final String imageUrl = imagePatch.isNotEmpty
        ? (imagePatch.startsWith('http')
            ? imagePatch
            : '$_baseUrl/uploads/$imagePatch')
        : '';

    // ── Warna & ikon status ──────────────────────────────────────────────────
    Color statusColor = AppColors.textPrimary;
    IconData statusIcon = Icons.help_outline_rounded;
    Color statusBgColor = AppColors.surfaceVariant;

    final String lblLower = label.toLowerCase();
    if (lblLower == 'bad' ||
        lblLower.contains('rotten') ||
        lblLower.contains('damage') ||
        lblLower.contains('rusak')) {
      statusColor = AppColors.error;
      statusIcon = Icons.cancel_rounded;
      statusBgColor = AppColors.errorLight;
    } else if (lblLower == 'good' ||
        lblLower.contains('fresh') ||
        lblLower.contains('baik')) {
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
            // ── Thumbnail gambar (kiri) ──────────────────────────────────────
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
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(
                          Icons.egg_alt_rounded,
                          size: 36,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    )
                  : const Center(
                      child: Icon(
                        Icons.egg_alt_rounded,
                        size: 36,
                        color: AppColors.textTertiary,
                      ),
                    ),
            ),

            // ── Info (kanan) ──────────────────────────────────────────────────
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
                          // Badge status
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

                          // Confidence
                          Row(
                            children: [
                              const Icon(
                                Icons.speed_rounded,
                                color: AppColors.textTertiary,
                                size: 16,
                              ),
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

                          // Tanggal
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                color: AppColors.textTertiary,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textTertiary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Tombol Hapus ─────────────────────────────────────────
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
                        if (value == 'delete') {
                          _deleteHistory(item['id'] as int);
                        }
                      },
                      itemBuilder: (BuildContext ctx) => [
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
                                child: const Icon(
                                  Icons.delete_rounded,
                                  size: 16,
                                  color: AppColors.error,
                                ),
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
