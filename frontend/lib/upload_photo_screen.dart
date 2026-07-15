import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'result_screen.dart';
import 'user_session.dart';
import 'app_theme.dart';

class UploadPhotoScreen extends StatefulWidget {
  /// Jika diteruskan dari kamera, gambar langsung ter-set (sebagai bytes)
  final Uint8List? initialImageBytes;
  final String? initialImageName;

  const UploadPhotoScreen({
    super.key,
    this.initialImageBytes,
    this.initialImageName,
  });

  @override
  State<UploadPhotoScreen> createState() => _UploadPhotoScreenState();
}

class _UploadPhotoScreenState extends State<UploadPhotoScreen>
    with TickerProviderStateMixin {
  // ─── State ─────────────────────────────────────────────────────────────────
  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'image.jpg';
  bool _isLoading = false;
  String _statusMessage = '';

  // ─── URL API ────────────────────────────────────────────────────────────────
  static const String _flaskBaseUrl = 'http://127.0.0.1:8000';
  static const String _nodeBaseUrl = 'http://127.0.0.1:5000';

  // Progress animation
  late AnimationController _progressController;
  late Animation<double> _progressAnim;

  @override
  void initState() {
    super.initState();
    if (widget.initialImageBytes != null) {
      _selectedImageBytes = widget.initialImageBytes;
      _selectedImageName = widget.initialImageName ?? 'image.jpg';
    }
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _progressAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  // ─── Pilih gambar dari galeri ───────────────────────────────────────────────
  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = picked.name;
        _statusMessage = '';
      });
    }
  }

  // ─── Proses scan — upload ke Flask, simpan ke Node.js ─────────────────────
  Future<void> _scanImage() async {
    if (_selectedImageBytes == null) {
      _showSnack('Pilih foto terlebih dahulu!', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Mengirim gambar ke model AI...';
    });
    _progressController.forward(from: 0);

    try {
      // 1️⃣  Upload ke Flask ML API
      final flaskUri = Uri.parse('$_flaskBaseUrl/predict');
      final request = http.MultipartRequest('POST', flaskUri);
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _selectedImageBytes!,
          filename: _selectedImageName,
        ),
      );

      setState(() => _statusMessage = 'Menganalisis telur...');
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode != 200) {
        final errJson = json.decode(responseBody);
        throw Exception(errJson['error'] ?? 'Prediksi gagal');
      }

      final Map<String, dynamic> mlResult = json.decode(responseBody);
      final String label = mlResult['label'] ?? 'Unknown';
      final double confidence = (mlResult['confidence'] as num).toDouble();
      final double probGood = (mlResult['prob_good'] as num).toDouble();
      final double probBad = (mlResult['prob_bad'] as num).toDouble();

      // Normalisasi label agar sesuai ENUM DB: enum('Bad', 'Good')
      // ML model mungkin mengembalikan 'Good Egg', 'Bad Egg', 'good', dst.
      final String labelNormalized = _normalizeLabelForDB(label);

      // 2️⃣  Simpan ke history Node.js backend
      setState(() => _statusMessage = 'Menyimpan ke riwayat...');
      final bool saved = await _saveHistory(
        label: labelNormalized,
        confidence: confidence,
      );

      if (!saved && mounted) {
        // Tetap lanjut ke result screen, tapi beri tahu user
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Prediksi selesai, tapi gagal simpan ke riwayat'),
            backgroundColor: AppColors.warning,
          ),
        );
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      _progressController.stop();

      // 3️⃣  Navigasi ke ResultScreen
      Navigator.pushReplacement(
        context,
        SmoothPageRoute(
          page: ResultScreen(
            label: label,
            confidence: confidence,
            probGood: probGood,
            probBad: probBad,
            imageBytes: _selectedImageBytes,
          ),
        ),
      );
    } on SocketException {
      _handleError(
        'Tidak dapat terhubung ke server ML.\n'
        'Pastikan Flask berjalan di port 8000.',
      );
    } catch (e) {
      String cleanMsg = e.toString();
      if (cleanMsg.startsWith('Exception: ')) {
        cleanMsg = cleanMsg.substring(11);
      }
      _handleError(cleanMsg);
    }
  }

  // ─── Normalisasi label dari ML → sesuai ENUM DB ('Bad' | 'Good') ──────────
  String _normalizeLabelForDB(String rawLabel) {
    final String lower = rawLabel.toLowerCase().trim();
    if (lower.contains('good') ||
        lower.contains('baik') ||
        lower.contains('fresh')) {
      return 'Good';
    } else if (lower.contains('bad') ||
        lower.contains('rotten') ||
        lower.contains('rusak') ||
        lower.contains('damage')) {
      return 'Bad';
    }
    // fallback: ambil kata pertama, kapitalisasi
    final String first = rawLabel.trim().split(' ').first;
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }

  // ─── Simpan history ke Node.js dengan upload gambar (multipart) ───────────
  Future<bool> _saveHistory({
    required String label,
    required double confidence,
  }) async {
    try {
      final dynamic userId = UserSession.user?['id'] ?? 0;
      if (userId == 0) {
        debugPrint('Warning: UserSession.user tidak ada, skip simpan history');
        return false;
      }

      // Gunakan MultipartRequest agar file gambar ikut terkirim ke backend
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_nodeBaseUrl/api/history'),
      );

      // Field teks
      request.fields['id_users'] = userId.toString();
      request.fields['label_hasil'] = label; // 'Good' atau 'Bad'
      request.fields['confidence_score'] = confidence.toStringAsFixed(4);

      // Lampirkan file gambar jika ada (field name harus 'image' sesuai backend)
      if (_selectedImageBytes != null) {
        final ext = _selectedImageName.contains('.')
            ? _selectedImageName.split('.').last
            : 'jpg';
        final mimeType = ext == 'png' ? 'image/png' : 'image/jpeg';

        request.files.add(
          http.MultipartFile.fromBytes(
            'image', // ← nama field di multer backend
            _selectedImageBytes!,
            filename: _selectedImageName,
            contentType: MediaType('image', ext == 'png' ? 'png' : 'jpeg'),
          ),
        );
        debugPrint('Upload gambar: $_selectedImageName ($mimeType)');
      }

      debugPrint(
        'Saving history multipart: user=$userId, label=$label, conf=$confidence',
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 20),
      );
      final respBody = await streamed.stream.bytesToString();

      if (streamed.statusCode == 201) {
        debugPrint('✅ History + gambar tersimpan. Response: $respBody');
        return true;
      } else {
        debugPrint('❌ Backend error ${streamed.statusCode}: $respBody');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Exception saat simpan history: $e');
      return false;
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────
  void _handleError(String message) {
    if (!mounted) return;
    _progressController.stop();
    setState(() {
      _isLoading = false;
      _statusMessage = '';
    });
    _showSnack(message, isError: true);
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: buildPremiumAppBar(
        context: context,
        title: 'Upload Foto',
        titleIcon: Icons.add_photo_alternate_rounded,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Preview Gambar ─────────────────────────────────────────────
              Expanded(
                child: StaggeredFadeSlide(
                  index: 0,
                  child: GestureDetector(
                    onTap: _isLoading ? null : _pickFromGallery,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _selectedImageBytes != null
                              ? AppColors.primary.withOpacity(0.5)
                              : AppColors.border,
                          width: _selectedImageBytes != null ? 2 : 1,
                        ),
                        boxShadow: _selectedImageBytes != null
                            ? AppShadows.glow(
                                AppColors.primary.withOpacity(0.3),
                              )
                            : AppShadows.soft,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _selectedImageBytes != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.memory(
                                  _selectedImageBytes!,
                                  fit: BoxFit.cover,
                                ),
                                // Overlay gradient
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 80,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.5),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                // Overlay "Ganti Foto"
                                Positioned(
                                  bottom: 16,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.edit_rounded,
                                          color: AppColors.primary,
                                          size: 16,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Ganti Foto',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.primary.withOpacity(0.1),
                                        AppColors.primary.withOpacity(0.03),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 48,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Ketuk untuk pilih foto',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'JPG / PNG • Maks 10 MB',
                                  style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Loading Status ─────────────────────────────────────────────
              if (_isLoading) ...[
                StaggeredFadeSlide(
                  index: 0,
                  child: GlassCard(
                    padding: const EdgeInsets.all(18),
                    color: AppColors.primarySurface,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                                strokeWidth: 2.5,
                                value: null,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                _statusMessage,
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedBuilder(
                          animation: _progressAnim,
                          builder: (context, _) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _progressAnim.value,
                                minHeight: 4,
                                backgroundColor: AppColors.primary.withOpacity(
                                  0.15,
                                ),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Tombol Pilih dari Galeri ────────────────────────────────────
              if (!_isLoading) ...[
                StaggeredFadeSlide(
                  index: 1,
                  child: SecondaryButton(
                    label: 'Pilih dari Galeri',
                    icon: Icons.photo_library_outlined,
                    onPressed: _pickFromGallery,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // ── Tombol Scan ─────────────────────────────────────────────────
              StaggeredFadeSlide(
                index: 2,
                child: AnimatedOpacity(
                  opacity: _selectedImageBytes != null ? 1.0 : 0.45,
                  duration: const Duration(milliseconds: 300),
                  child: PrimaryButton(
                    label: _isLoading ? 'Memproses...' : 'Scan Sekarang',
                    icon: _isLoading ? null : Icons.document_scanner_outlined,
                    isLoading: _isLoading,
                    onPressed: _isLoading ? null : _scanImage,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
