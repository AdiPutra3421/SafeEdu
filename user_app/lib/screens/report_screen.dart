import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/report_model.dart';
import '../services/api_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class ReportScreen extends StatefulWidget {
  final Function(PengaduanModel) onReportSubmitted;
  final List<PengaduanModel> existingReports;

  const ReportScreen({
    super.key,
    required this.onReportSubmitted,
    this.existingReports = const [],
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();

  String _reportType = 'fasilitas'; // 'fasilitas' or 'kode_etik'
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descController = TextEditingController();

  List<dynamic> _apiFasilitas = [];
  int? _selectedFasilitasId;
  List<Map<String, dynamic>> _apiKategori = [];
  bool _isLoadingKategori = true;
  String? _kategoriLoadError;
  String _selectedCategory = 'Pendingin Ruangan (AC)';

  String _selectedUrgency = 'Sedang';
  bool _isAnonymous = false;
  PlatformFile? _selectedFile;
  bool _isSubmitting = false;

  final List<String> _facilityCategories = [
    'Pendingin Ruangan (AC)',
    'Komputer & Jaringan IT',
    'Multimedia & Proyektor',
    'Sanitasi & Perpipaan Air',
    'Kelistrikan & Penerangan',
    'Mebel (Meja & Kursi Rusak)',
    'Pintu & Jendela Gedung',
    'Lainnya (Sertakan Deskripsi)',
  ];

  final List<String> _ethicsCategories = [
    'Perundungan / Bullying',
    'Pelecehan Verbal / Fisik',
    'Kecurangan Akademik',
    'Merokok & Vandalisme',
    'Pelanggaran Tata Tertib',
    'Diskriminasi & Intimidasi',
    'Pelanggaran Privasi',
    'Lainnya (Sertakan Kronologi)',
  ];

  @override
  void initState() {
    super.initState();
    _fetchFasilitas();
    _fetchKategori();
  }

  int? get _selectedKategoriId {
    final jenis = _reportType == 'fasilitas' ? 'fasilitas' : 'etik';
    for (final kategori in _apiKategori) {
      if (kategori['jenis'] == jenis) {
        return int.tryParse('${kategori['id']}');
      }
    }
    return null;
  }

  String? get _selectedKategoriName {
    final jenis = _reportType == 'fasilitas' ? 'fasilitas' : 'etik';
    for (final kategori in _apiKategori) {
      if (kategori['jenis'] == jenis) {
        return kategori['nama']?.toString();
      }
    }
    return null;
  }

  Future<void> _fetchKategori() async {
    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/kategori'));
      if (response.statusCode != 200) {
        throw Exception('Server mengembalikan status ${response.statusCode}.');
      }

      final body = json.decode(response.body);
      if (body is! Map || body['success'] != true || body['data'] is! List) {
        throw const FormatException('Format data kategori tidak valid.');
      }

      if (!mounted) return;
      setState(() {
        _apiKategori =
            (body['data'] as List).whereType<Map<String, dynamic>>().toList();
        _kategoriLoadError = null;
      });
    } catch (e) {
      debugPrint('Error fetching kategori: $e');
      if (!mounted) return;
      setState(() {
        _kategoriLoadError =
            'Gagal memuat kategori laporan. Periksa koneksi lalu coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _isLoadingKategori = false);
    }
  }

  Future<void> _fetchFasilitas() async {
    try {
      final res =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/fasilitas'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _apiFasilitas = data['data'] is List ? data['data'] : [];
            if (_apiFasilitas.isNotEmpty) {
              _selectedFasilitasId =
                  int.tryParse('${_apiFasilitas.first['id']}');
            }
          });
        }
      }
    } catch (e) {
      print('Error fetching fasilitas: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _switchType(String type) {
    final removedNonPhoto = type == 'fasilitas' &&
        _selectedFile != null &&
        !_isPhotoFile(_selectedFile!);

    setState(() {
      _reportType = type;
      _selectedCategory = type == 'fasilitas'
          ? _facilityCategories.first
          : _ethicsCategories.first;
      if (removedNonPhoto) _selectedFile = null;
      if (type == 'kode_etik') {
        _isAnonymous = true; // Default to anonymous for safety
      }
    });

    if (removedNonPhoto) {
      _showError('Lampiran PDF dihapus. Laporan fasilitas memerlukan foto.');
    }
  }

  bool _isPhotoFile(PlatformFile file) =>
      const {'jpg', 'jpeg', 'png'}.contains(file.extension?.toLowerCase());

  Future<void> _pickAttachment() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _reportType == 'fasilitas'
            ? ['jpg', 'jpeg', 'png']
            : ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (file == null) return;
      if (!mounted) return;
      if (_reportType == 'fasilitas' && !_isPhotoFile(file)) {
        _showError(
            'Pilih file foto JPG, JPEG, atau PNG untuk laporan fasilitas.');
        return;
      }
      setState(() => _selectedFile = file);
    } catch (e) {
      print('Error picking file: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memilih file. Coba kembali.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  bool _isMeaningfulText(String value, {double minLetterRatio = 0.5}) {
    final text = value.toLowerCase().trim();
    if (text.isEmpty) return false;
    final noSpaces = text.replaceAll(RegExp(r'\s+'), '');
    if (noSpaces.isEmpty) return false;

    final letters = RegExp(r'[a-z]').allMatches(text).length;
    if (letters / noSpaces.length < minLetterRatio) return false;

    final letterWords = text
        .split(RegExp(r'\s+'))
        .where((w) => RegExp(r'[a-z]{3,}').hasMatch(w))
        .length;
    return letterWords >= 2;
  }

  String? _validateLocation(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Lokasi insiden wajib dicantumkan';
    final letters = RegExp(r'[a-zA-Z]').allMatches(text).length;
    final compactLength = text.replaceAll(RegExp(r'\s+'), '').length;
    if (letters < 3 || compactLength == 0 || letters / compactLength < 0.25) {
      return 'Masukkan lokasi yang jelas, bukan angka acak';
    }
    if (text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length <
            2 ||
        !RegExp(r'[a-zA-Z]{3,}').hasMatch(text)) {
      return 'Lokasi harus memuat keterangan tempat yang jelas';
    }
    return null;
  }

  String _normalizeDuplicateText(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    // 1. Batasan Maksimal 5 Laporan Aktif (Semua Kategori)
    final activeReportsCount = widget.existingReports
        .where((r) => r.status == 'menunggu' || r.status == 'diproses')
        .length;
    if (activeReportsCount >= 5) {
      _showError(
          'Anda sudah memiliki 5 laporan aktif. Tunggu hingga laporan sebelumnya selesai sebelum membuat laporan baru.');
      return;
    }

    // 2. Batasan judul dan deskripsi yang sama jika belum selesai
    final judul = _titleController.text.trim();
    final deskripsi = _descController.text.trim();
    final normalizedTitle = _normalizeDuplicateText(judul);
    final normalizedDesc = _normalizeDuplicateText(deskripsi);

    final duplicateActive = widget.existingReports.any((r) {
      final isActive = r.status == 'menunggu' || r.status == 'diproses';
      if (!isActive) return false;
      return _normalizeDuplicateText(r.judul) == normalizedTitle &&
          _normalizeDuplicateText(r.deskripsi) == normalizedDesc;
    });

    if (duplicateActive) {
      _showError(
          'Laporan dengan judul dan deskripsi yang sama sedang diproses atau belum selesai.');
      return;
    }

    if (_formKey.currentState!.validate()) {
      if (_reportType == 'fasilitas' &&
          (_selectedFile == null || !_isPhotoFile(_selectedFile!))) {
        _showError('Lampirkan foto fasilitas sebelum mengirim laporan.');
        return;
      }

      // Tampilkan dialog konfirmasi
      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  _reportType == 'fasilitas'
                      ? Icons.build_circle_outlined
                      : Icons.shield_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                const Text('Kirim Laporan?'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Apakah data laporan Anda sudah benar? Laporan akan langsung masuk ke antrean verifikasi Admin SafeEdu.',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.secondaryMuted),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Tipe: ${_reportType == 'fasilitas' ? 'Fasilitas Sekolah' : 'Pelanggaran Kode Etik'}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(
                          _reportType == 'fasilitas'
                              ? 'Fasilitas: ${_apiFasilitas.firstWhere((f) => f['id'] == _selectedFasilitasId, orElse: () => {
                                    'nama': '-'
                                  })['nama']}'
                              : 'Kategori: $_selectedCategory',
                          style: const TextStyle(fontSize: 12)),
                      Text(
                          'Pelapor: ${_isAnonymous ? 'Anonim (Dirahasiakan)' : "${AuthService.instance.nama ?? 'User'} (Terbuka)"}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Periksa Kembali'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _sendReportToApi();
                },
                child: const Text('Kirim Sekarang'),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _sendReportToApi() async {
    if (_reportType == 'fasilitas' &&
        (_selectedFile == null || !_isPhotoFile(_selectedFile!))) {
      _showError('Lampirkan foto fasilitas sebelum mengirim laporan.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final kategoriId = _selectedKategoriId;
      if (kategoriId == null) {
        _showError(_kategoriLoadError ??
            'Kategori laporan untuk jenis ini tidak tersedia.');
        return;
      }
      final userId = AuthService.instance.userId;

      if (userId == null) {
        _showError(
            'Anda harus login terlebih dahulu sebelum mengirim laporan.');
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/api/pengaduan'),
      );

      request.fields['user_id'] = userId.toString();
      request.fields['kategori_id'] = kategoriId.toString();
      if (_reportType == 'fasilitas' && _selectedFasilitasId != null) {
        request.fields['fasilitas_id'] = _selectedFasilitasId.toString();
      }
      request.fields['judul'] = _titleController.text.trim();
      request.fields['deskripsi'] = _descController.text.trim();
      request.fields['lokasi_kejadian'] = _locationController.text.trim();
      if (_reportType != 'fasilitas') {
        request.fields['urgency'] = switch (_selectedUrgency) {
          'Mendesak' => 'urgent',
          'Rendah' => 'low',
          _ => 'medium',
        };
      }
      request.fields['is_anonim'] = _isAnonymous ? '1' : '0';

      if (_selectedFile != null) {
        final bytes = await _selectedFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'file_bukti',
          bytes,
          filename: _selectedFile!.name,
        ));
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 201) {
        final body = json.decode(response.body);
        final data = body['data'];
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Format respons laporan tidak valid.');
        }

        final newReport = PengaduanModel(
          id: int.tryParse('${data['id']}') ?? 0,
          userId: int.tryParse('${data['user_id']}') ?? 0,
          kategoriId: int.tryParse('${data['kategori_id']}') ?? 0,
          fasilitasId: data['fasilitas_id'] == null
              ? null
              : int.tryParse('${data['fasilitas_id']}'),
          judul: data['judul'],
          deskripsi: data['deskripsi'],
          lokasiKejadian: data['lokasi_kejadian'],
          status: data['status'],
          isAnonim: data['is_anonim'] == 1 ||
              data['is_anonim'] == '1' ||
              data['is_anonim'] == true,
          createdAt: data['created_at'],
          fileBuktiUrl: data['file_bukti_url']?.toString(),
          namaKategori: (data['kategori'] as Map?)?['nama']?.toString() ??
              _selectedKategoriName,
          kategoriJenis: _reportType == 'fasilitas' ? 'fasilitas' : 'etik',
        );

        widget.onReportSubmitted(newReport);

        _titleController.clear();
        _locationController.clear();
        _descController.clear();
        if (mounted) {
          setState(() {
            _selectedFile = null;
          });
        }

        _showSuccess(
            'Laporan REP-2026-${newReport.id} berhasil dikirim ke Admin!');
      } else {
        _handleApiError(response);
      }
    } catch (e) {
      _showError('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleApiError(http.Response response) {
    String message = 'Gagal mengirim laporan. Silakan coba lagi.';
    try {
      final data = json.decode(response.body);
      final errors = data['errors'];
      if (errors is Map && errors.containsKey('kategori_id')) {
        message =
            'Kategori laporan sudah berubah atau tidak tersedia. Muat ulang halaman lalu coba lagi.';
      } else if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;
        message = firstError is List && firstError.isNotEmpty
            ? firstError.first.toString()
            : firstError.toString();
      } else if (errors is List && errors.isNotEmpty) {
        message = errors.first.toString();
      } else if (data['message'] != null) {
        message = data['message'].toString();
      }
    } catch (e) {
      debugPrint('Error parsing report API response: $e');
    }
    _showError(message);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
        content: Text(message),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFacility = _reportType == 'fasilitas';
    final categories = isFacility ? _facilityCategories : _ethicsCategories;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Buat Laporan Baru'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded,
                color: AppColors.textMuted),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (_) => Container(
                  padding: const EdgeInsets.all(20),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Panduan Pengisian Laporan',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      SizedBox(height: 10),
                      Text(
                          '1. Pilih jenis laporan yang tepat (Fasilitas atau Kode Etik).\n2. Cantumkan lokasi sedetail mungkin untuk mempermudah teknisi/tim respon.\n3. Khusus pelanggaran kode etik, Anda dapat memilih mode Anonim agar identitas tetap terlindungi.',
                          style: TextStyle(fontSize: 13, height: 1.5)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Segmented Report Type Selector
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _switchType('fasilitas'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isFacility
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isFacility
                                ? [
                                    BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.25),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2))
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.build_rounded,
                                  size: 16,
                                  color: isFacility
                                      ? Colors.white
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Fasilitas Sekolah',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isFacility
                                        ? Colors.white
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _switchType('kode_etik'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isFacility
                                ? const Color(0xFFE11D48)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: !isFacility
                                ? [
                                    BoxShadow(
                                        color: const Color(0xFFE11D48)
                                            .withValues(alpha: 0.25),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2))
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shield_rounded,
                                  size: 16,
                                  color: !isFacility
                                      ? Colors.white
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Kode Etik & Tertib',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: !isFacility
                                        ? Colors.white
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Notification banner regarding category
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isFacility ? AppColors.facilityBg : AppColors.ethicsBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: isFacility
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFFECDD3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      isFacility
                          ? Icons.info_outline
                          : Icons.lock_outline_rounded,
                      size: 18,
                      color: isFacility
                          ? AppColors.facilityText
                          : AppColors.ethicsText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isFacility
                            ? 'Laporan fasilitas akan diverifikasi admin & diteruskan ke teknisi sarpras.'
                            : 'Laporan pelanggaran kode etik bersifat rahasia & ditangani langsung Satgas/BK.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isFacility
                              ? AppColors.facilityText
                              : AppColors.ethicsText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Title Field
              const Text('Judul Laporan *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s!():?,./]')),
                ],
                decoration: InputDecoration(
                  hintText: isFacility
                      ? 'Contoh: AC Meneteskan Air di Lab 302'
                      : 'Contoh: Dugaan Intimidasi di Kantin',
                  hintStyle:
                      const TextStyle(fontSize: 13, color: AppColors.textLight),
                ),
                validator: (val) {
                  final v = val == null ? '' : val.trim();
                  if (v.isEmpty) return 'Judul laporan wajib diisi';
                  if (v.length < 10) return 'Judul laporan minimal 10 karakter';
                  if (!_isMeaningfulText(v)) {
                    return 'Judul harus berupa kata yang jelas, tidak boleh hanya huruf dan angka acak';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Facility / Category Field
              isFacility
                  ? Row(
                      children: const [
                        Text('Pilih Fasilitas atau Sarana *',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        SizedBox(width: 6),
                        Text('(Sarana & Prasarana)',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.normal)),
                      ],
                    )
                  : const Text('Kategori Masalah *',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              isFacility
                  ? DropdownButtonFormField<int>(
                      key: ValueKey('fasilitas_$_reportType'),
                      initialValue: _selectedFasilitasId,
                      items: _apiFasilitas.map((f) {
                        return DropdownMenuItem<int>(
                            value: f['id'],
                            child: Text(f['nama'] ?? '-',
                                style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedFasilitasId = val);
                        }
                      },
                      decoration: const InputDecoration(
                        hintText: 'Pilih fasilitas atau sarana yang rusak',
                        hintStyle:
                            TextStyle(fontSize: 13, color: AppColors.textLight),
                      ),
                    )
                  : DropdownButtonFormField<String>(
                      key: ValueKey('category_$_reportType'),
                      initialValue: _selectedCategory,
                      items: categories.map((cat) {
                        return DropdownMenuItem(
                            value: cat,
                            child: Text(cat,
                                style: const TextStyle(fontSize: 13)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                      decoration: const InputDecoration(),
                    ),
              if (_isLoadingKategori) ...[
                const SizedBox(height: 6),
                const Text(
                  'Memuat kategori laporan...',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ] else if (_kategoriLoadError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _kategoriLoadError!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ] else if (_selectedKategoriId == null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Kategori untuk jenis laporan ini belum tersedia.',
                  style: TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],

              const SizedBox(height: 16),

              // Location Field
              const Text('Lokasi Insiden / Sarana *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _locationController,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s!():?,./]')),
                ],
                decoration: const InputDecoration(
                  hintText: 'Contoh: Gedung B Lantai 2 Ruang Kelas 204',
                  hintStyle:
                      TextStyle(fontSize: 13, color: AppColors.textLight),
                  prefixIcon: Icon(Icons.location_on_outlined,
                      size: 18, color: AppColors.textMuted),
                ),
                validator: _validateLocation,
              ),

              const SizedBox(height: 16),

              if (!isFacility) ...[
                const Text('Tingkat Urgensi *',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildUrgencyChip('Rendah', const Color(0xFF10B981)),
                    const SizedBox(width: 8),
                    _buildUrgencyChip('Sedang', const Color(0xFFF59E0B)),
                    const SizedBox(width: 8),
                    _buildUrgencyChip('Mendesak', const Color(0xFFEF4444)),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Description Field
              const Text('Rincian Kronologi & Keterangan *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descController,
                maxLines: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s!():?,./]')),
                ],
                decoration: const InputDecoration(
                  hintText:
                      'Jelaskan kronologi kejadian secara runtut tanda kerusakan atau pihak yang terlibat...',
                  hintStyle:
                      TextStyle(fontSize: 13, color: AppColors.textLight),
                ),
                validator: (val) {
                  final v = val == null ? '' : val.trim();
                  if (v.length < 30) {
                    return 'Mohon jelaskan kronologi kejadian secara detail (minimal 30 karakter)';
                  }
                  if (!_isMeaningfulText(v, minLetterRatio: 0.3)) {
                    return 'Deskripsi harus berupa kalimat yang jelas, tidak boleh hanya huruf dan angka acak';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Attachment Uploader
              Text(
                isFacility
                    ? 'Foto Bukti Fasilitas *'
                    : 'Lampiran Bukti Foto / Dokumen (Opsional)',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickAttachment,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppColors.border, style: BorderStyle.solid),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedFile != null
                            ? Icons.attach_file_rounded
                            : Icons.cloud_upload_outlined,
                        color: _selectedFile != null
                            ? AppColors.accentTeal
                            : AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedFile?.name ??
                              (isFacility
                                  ? 'Unggah foto fasilitas'
                                  : 'Unggah foto atau dokumen pendukung'),
                          style: TextStyle(
                            fontSize: 13,
                            color: _selectedFile != null
                                ? AppColors.textMain
                                : AppColors.textMuted,
                            fontWeight: _selectedFile != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (_selectedFile != null) ...[
                        const Icon(Icons.check_circle,
                            color: Color(0xFF10B981), size: 18),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => setState(() => _selectedFile = null),
                          child: const Icon(Icons.close,
                              size: 18, color: AppColors.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isFacility
                    ? 'Wajib diisi. JPG, JPEG, atau PNG; maksimal 5 MB.'
                    : 'Opsional. JPG, JPEG, PNG, atau PDF; maksimal 5 MB.',
                style:
                    const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),

              const SizedBox(height: 18),

              // Anonymous Option Toggle
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.visibility_off_outlined,
                            size: 18,
                            color: _isAnonymous
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kirim sebagai Anonim',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Identitas nama disembunyikan dari publik',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: _isAnonymous,
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) => setState(() => _isAnonymous = val),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(_isSubmitting
                      ? 'Mengirim Laporan...'
                      : 'Kirim Laporan ke SafeEdu'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFacility
                        ? AppColors.primary
                        : const Color(0xFFE11D48),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUrgencyChip(String label, Color color) {
    final isSelected = _selectedUrgency == label;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _selectedUrgency = label),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color:
                  isSelected ? color.withValues(alpha: 0.1) : AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? color.withValues(alpha: 0.55)
                    : AppColors.border,
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.circle,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? color : AppColors.textMain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
