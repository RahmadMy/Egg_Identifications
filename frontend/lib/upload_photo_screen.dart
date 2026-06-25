import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'result_screen.dart';
import 'user_session.dart';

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

class _UploadPhotoScreenState extends State<UploadPhotoScreen> {
  // ─── State ─────────────────────────────────────────────────────────────────
  Uint8List? _selectedImageBytes;
  String _selectedImageName = 'image.jpg';
  bool _isLoading = false;
  String _statusMessage = '';

  // ─── URL API ────────────────────────────────────────────────────────────────
  // Ganti dengan IP lokal PC jika test di device fisik, contoh: 192.168.1.x
  static const String _flaskBaseUrl = 'http://127.0.0.1:8000';
  static const String _nodeBaseUrl  = 'http://127.0.0.1:5000';

  @override
  void initState() {
    super.initState();
    if (widget.initialImageBytes != null) {
      _selectedImageBytes = widget.initialImageBytes;
      _selectedImageName  = widget.initialImageName ?? 'image.jpg';
    }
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
        _selectedImageName  = picked.name;
        _statusMessage      = '';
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
      _isLoading     = true;
      _statusMessage = 'Mengirim gambar ke model AI...';
    });

    try {
      // 1️⃣  Upload ke Flask ML API
      final flaskUri = Uri.parse('$_flaskBaseUrl/predict');
      final request  = http.MultipartRequest('POST', flaskUri);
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
      final String  label      = mlResult['label']      ?? 'Unknown';
      final double  confidence = (mlResult['confidence'] as num).toDouble();
      final double  probGood   = (mlResult['prob_good']  as num).toDouble();
      final double  probBad    = (mlResult['prob_bad']   as num).toDouble();

      // 2️⃣  Simpan ke history Node.js backend
      setState(() => _statusMessage = 'Menyimpan ke riwayat...');
      await _saveHistory(
        label:      label,
        confidence: confidence,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      // 3️⃣  Navigasi ke ResultScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            label:       label,
            confidence:  confidence,
            probGood:    probGood,
            probBad:     probBad,
            imageBytes:  _selectedImageBytes,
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

  // ─── Simpan history ke Node.js ─────────────────────────────────────────────
  Future<void> _saveHistory({
    required String label,
    required double confidence,
  }) async {
    try {
      final userId = UserSession.user?['id'] ?? 1;
      final body   = json.encode({
        'id_users'        : userId,
        'id_model'        : 1,
        'image_path'      : _selectedImageName,
        'label_hasil'     : label,
        'confidence_score': confidence.toStringAsFixed(2),
      });

      await http.post(
        Uri.parse('$_nodeBaseUrl/api/history'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 10));
    } catch (_) {
      debugPrint('Warning: Gagal simpan history ke backend');
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────
  void _handleError(String message) {
    if (!mounted) return;
    setState(() {
      _isLoading     = false;
      _statusMessage = '';
    });
    _showSnack(message, isError: true);
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1F2937), size: 20),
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
              'Upload Photo',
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
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Preview Gambar ─────────────────────────────────────────────
              Expanded(
                child: GestureDetector(
                  onTap: _isLoading ? null : _pickFromGallery,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _selectedImageBytes != null
                            ? const Color(0xFF6366F1)
                            : const Color(0xFFE5E7EB),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _selectedImageBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              // ✅ Image.memory — kompatibel Flutter Web
                              Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
                              // Overlay "Ganti Foto"
                              Positioned(
                                bottom: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.55),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.edit, color: Colors.white, size: 14),
                                      SizedBox(width: 4),
                                      Text(
                                        'Ganti Foto',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600),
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
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1).withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 44,
                                  color: Color(0xFF6366F1),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Ketuk untuk pilih foto',
                                style: TextStyle(
                                  color: Color(0xFF374151),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'JPG / PNG • Maks 10 MB',
                                style: TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Loading Status ─────────────────────────────────────────────
              if (_isLoading) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFF6366F1).withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Color(0xFF6366F1), strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _statusMessage,
                          style: const TextStyle(
                            color: Color(0xFF4338CA),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Tombol Pilih dari Galeri ────────────────────────────────────
              if (!_isLoading) ...[
                OutlinedButton.icon(
                  onPressed: _pickFromGallery,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    side: const BorderSide(
                        color: Color(0xFF6366F1), width: 1.5),
                  ),
                  icon: const Icon(Icons.photo_library_outlined,
                      color: Color(0xFF6366F1)),
                  label: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      color: Color(0xFF6366F1),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // ── Tombol Scan ─────────────────────────────────────────────────
              AnimatedOpacity(
                opacity: _selectedImageBytes != null ? 1.0 : 0.45,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    boxShadow: _selectedImageBytes != null
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.4),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            )
                          ]
                        : [],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _scanImage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner_outlined,
                            color: Colors.white, size: 22),
                    label: Text(
                      _isLoading ? 'Memproses...' : 'Scan Sekarang',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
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
